<?php

declare(strict_types=1);

namespace App\Tests\Functional;

use App\Command\MigrateDatabaseCommand;
use App\Command\MigrationsPlanCommand;
use App\Database\BaselineMigrationGuard;
use Doctrine\DBAL\Connection;
use Doctrine\DBAL\DriverManager;
use Doctrine\Migrations\Configuration\Connection\ExistingConnection;
use Doctrine\Migrations\Configuration\Migration\ConfigurationArray;
use Doctrine\Migrations\DependencyFactory;
use Doctrine\Migrations\Tools\Console\Command\MigrateCommand;
use Doctrine\Migrations\Tools\Console\Command\UpToDateCommand;
use Doctrine\ORM\EntityManagerInterface;
use Doctrine\ORM\Tools\SchemaTool;
use Symfony\Bundle\FrameworkBundle\Test\KernelTestCase;
use Symfony\Component\Console\Application;
use Symfony\Component\Console\Tester\CommandTester;
use Symfony\Component\Filesystem\Filesystem;

/**
 * One baseline migration for new projects, refused on a database that already has CWA's tables (#192). The baseline
 * here is written from the entities, so these tests hold before and after the template's history is squashed.
 */
final class BaselineMigrationTest extends KernelTestCase
{
    private const string BASELINE = 'CwaBaselineTest\Version20990101000000';
    private const string SITE = 'CwaSiteTest\Version20990102000000';

    private static string $directory;

    private Connection $connection;

    public static function setUpBeforeClass(): void
    {
        self::$directory = sys_get_temp_dir() . '/cwa-baseline-' . bin2hex(random_bytes(4));
        self::bootKernel();
        $entityManager = self::getContainer()->get(EntityManagerInterface::class);
        $sql = (new SchemaTool($entityManager))->getCreateSchemaSql($entityManager->getMetadataFactory()->getAllMetadata());
        self::writeMigration(self::BASELINE, $sql);
        self::writeMigration(self::SITE, ['CREATE TABLE site_extra (id INT NOT NULL)']);
        self::ensureKernelShutdown();
    }

    public static function tearDownAfterClass(): void
    {
        (new Filesystem())->remove(self::$directory);
    }

    protected function setUp(): void
    {
        self::bootKernel();
        $connection = self::getContainer()->get(Connection::class);
        \assert($connection instanceof Connection);
        $database = $connection->getParams()['dbname'] ?? null;
        if (!\is_string($database) || !str_contains($database, 'test')) {
            throw new \RuntimeException(\sprintf('This test empties the database. Refusing to run against "%s": point DATABASE_URL at a database whose name contains "test".', $database));
        }
        $this->connection = $connection;
        $this->connection->executeStatement('DROP SCHEMA public CASCADE');
        $this->connection->executeStatement('CREATE SCHEMA public');
    }

    public function testTheTemplatesMigrationsMatchTheEntities(): void
    {
        $this->migrate($this->history());

        self::assertSame([], $this->differences());
    }

    public function testANewProjectStartsFromTheBaselineAndMatchesTheEntities(): void
    {
        $this->migrate($this->baseline());

        self::assertSame([self::BASELINE], $this->recorded());
        self::assertSame([], $this->differences());
        $this->migrate($this->baseline());
    }

    public function testTheBaselineIsRefusedOnAnExistingDatabaseAndChangesNothing(): void
    {
        $this->existingSite();
        $before = $this->snapshot();

        $tester = $this->tester('app:database:migrate', $this->history() + $this->baseline());
        self::assertSame(1, $tester->execute([]));
        self::assertStringContainsString(self::BASELINE . " creates CWA's tables, but this database already has them", $tester->getDisplay());
        self::assertSame($before, $this->snapshot());

        // The lock is released, so the corrected deploy isn't kept waiting.
        $this->migrate($this->history());
    }

    public function testThePlanReportsTheRefusal(): void
    {
        $this->existingSite();
        $before = $this->snapshot();

        $tester = $this->tester('app:database:migrations-plan', $this->baseline());
        self::assertSame(1, $tester->execute([]));
        self::assertStringContainsString('already has them', $tester->getDisplay());
        self::assertStringNotContainsString('CWA_MIGRATIONS_PENDING', $tester->getDisplay());
        self::assertSame($before, $this->snapshot());
    }

    public function testAnExistingSiteStillRunsItsOwnMigrations(): void
    {
        $this->existingSite();
        $recorded = $this->recorded();

        $this->migrate($this->history() + ['CwaSiteTest' => self::$directory . '/CwaSiteTest']);

        self::assertEqualsCanonicalizing([...$recorded, self::SITE], $this->recorded());
        self::assertTrue($this->connection->createSchemaManager()->tablesExist(['site_extra']));
        self::assertSame('kept', $this->connection->fetchOne("SELECT reference FROM _acb_layout WHERE reference = 'kept'"));
    }

    public function testASiteThatSquashedItsOwnMigrationsRecordsTheNewOneAsTold(): void
    {
        $this->existingSite();
        $tester = $this->tester('app:database:migrate', $this->baseline());
        self::assertSame(1, $tester->execute([]));
        self::assertSame(1, preg_match('/dbal:run-sql "(INSERT .+)"/', $tester->getDisplay(), $matches));
        $this->connection->executeStatement($matches[1]);

        // Both the new release and, after a rollback, the old one have nothing to run.
        $before = $this->snapshot();
        $this->migrate($this->baseline());
        $this->migrate($this->history());
        self::assertSame($before, $this->snapshot());
    }

    /** @return array<string, string> */
    private function history(): array
    {
        return ['DoctrineMigrations' => self::getContainer()->getParameter('kernel.project_dir') . '/migrations'];
    }

    /** @return array<string, string> */
    private function baseline(): array
    {
        return ['CwaBaselineTest' => self::$directory . '/CwaBaselineTest'];
    }

    private function existingSite(): void
    {
        $this->migrate($this->history());
        $this->connection->executeStatement("INSERT INTO _acb_layout (id, reference, created_at, modified_at) VALUES (gen_random_uuid(), 'kept', NOW(), NOW())");
    }

    /** @param array<string, string> $paths */
    private function migrate(array $paths): void
    {
        $tester = $this->tester('app:database:migrate', $paths);
        self::assertSame(0, $tester->execute([]), $tester->getDisplay());
    }

    /**
     * The real commands, with Doctrine reading these migration directories on a connection of their own.
     *
     * @param array<string, string> $paths
     */
    private function tester(string $command, array $paths): CommandTester
    {
        $connection = DriverManager::getConnection($this->connection->getParams());
        $factory = DependencyFactory::fromConnection(new ConfigurationArray(['migrations_paths' => $paths]), new ExistingConnection($connection));
        $guard = new BaselineMigrationGuard($connection, $factory);
        $application = new Application();
        $application->addCommands([
            new MigrateCommand($factory, 'doctrine:migrations:migrate'),
            new UpToDateCommand($factory, 'doctrine:migrations:up-to-date'),
            new MigrateDatabaseCommand($connection, $guard),
            new MigrationsPlanCommand($connection, $factory, $guard),
        ]);

        return new CommandTester($application->find($command));
    }

    /** @return list<string> */
    private function differences(): array
    {
        $entityManager = self::getContainer()->get(EntityManagerInterface::class);
        $sql = (new SchemaTool($entityManager))->getUpdateSchemaSql($entityManager->getMetadataFactory()->getAllMetadata());

        return array_values(array_filter($sql, static fn (string $line): bool => !str_contains($line, 'doctrine_migration_versions')));
    }

    /** @return list<string> */
    private function recorded(): array
    {
        return $this->connection->fetchFirstColumn('SELECT version FROM doctrine_migration_versions ORDER BY version');
    }

    /** @return array<string, mixed> */
    private function snapshot(): array
    {
        return [
            'columns' => $this->connection->fetchAllAssociative("SELECT table_name, column_name, data_type, column_default, is_nullable FROM information_schema.columns WHERE table_schema = 'public' ORDER BY 1, 2"),
            'indexes' => $this->connection->fetchFirstColumn("SELECT indexdef FROM pg_indexes WHERE schemaname = 'public' ORDER BY 1"),
            'layouts' => $this->connection->fetchAllAssociative('SELECT * FROM _acb_layout ORDER BY id'),
            'recorded' => $this->connection->fetchAllAssociative('SELECT * FROM doctrine_migration_versions ORDER BY version'),
        ];
    }

    /** @param list<string> $sql */
    private static function writeMigration(string $class, array $sql): void
    {
        [$namespace, $name] = explode('\\', $class);
        $lines = implode("\n", array_map(static fn (string $line): string => '        $this->addSql(' . var_export($line, true) . ');', $sql));
        (new Filesystem())->dumpFile(self::$directory . "/{$namespace}/{$name}.php", <<<PHP
            <?php

            namespace {$namespace};

            final class {$name} extends \Doctrine\Migrations\AbstractMigration
            {
                public function up(\Doctrine\DBAL\Schema\Schema \$schema): void
                {
            {$lines}
                }
            }
            PHP);
    }
}
