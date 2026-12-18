<?php

declare(strict_types=1);

namespace App\Database;

use Doctrine\DBAL\Connection;
use Doctrine\Migrations\DependencyFactory;
use Doctrine\Migrations\Metadata\AvailableMigration;
use Symfony\Component\DependencyInjection\Attribute\Autowire;

/**
 * Finds a pending migration that creates CWA's tables in a database that already has them (#192): the template's
 * baseline copied into an existing site, or a site's own squashed migration it hasn't recorded yet.
 */
final readonly class BaselineMigrationGuard
{
    private const string TABLE = '_acb_abstract_component';

    public function __construct(
        private Connection $connection,
        #[Autowire(service: 'doctrine.migrations.dependency_factory')]
        private DependencyFactory $dependencyFactory,
    ) {
    }

    /**
     * Why the pending migrations can't run, or null when they can. Only reads.
     */
    public function refusal(): ?string
    {
        if (!$this->connection->createSchemaManager()->tablesExist([self::TABLE])) {
            return null;
        }
        foreach ($this->dependencyFactory->getMigrationStatusCalculator()->getNewMigrations()->getItems() as $pending) {
            if ($this->createsTables($pending)) {
                return $this->message((string) $pending->getVersion());
            }
        }

        return null;
    }

    private function createsTables(AvailableMigration $migration): bool
    {
        $file = (new \ReflectionClass($migration->getMigration()))->getFileName();

        return false !== $file && 1 === preg_match('/CREATE TABLE\s+"?' . self::TABLE . '\b/i', (string) file_get_contents($file));
    }

    private function message(string $version): string
    {
        return <<<MESSAGE
            {$version} creates CWA's tables, but this database already has them. Nothing was changed.

            - If you copied the template's baseline migration into an existing site: delete that file and keep the
              site's own migrations. The baseline is only for new projects.
            - If you replaced the site's own migrations with this one: check "doctrine:migrations:diff" finds no
              changes against a database the old ones built, then record it, which changes no tables:
              php bin/console dbal:run-sql "INSERT INTO doctrine_migration_versions (version, executed_at, execution_time) VALUES ('{$version}', NOW(), 0)"
            MESSAGE;
    }
}
