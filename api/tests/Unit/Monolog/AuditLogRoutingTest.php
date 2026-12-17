<?php

declare(strict_types=1);

namespace App\Tests\Unit\Monolog;

use Monolog\Formatter\GoogleCloudLoggingFormatter;
use Monolog\Formatter\RedactingFormatter;
use Monolog\Level;
use Monolog\LogRecord;
use PHPUnit\Framework\TestCase;
use Silverback\ApiComponentsBundle\Helper\AuditLog\Forwarding\AuditLogForwarder;
use Symfony\Component\Yaml\Yaml;

/**
 * The bundle forwards each audit log entry to its own channel at info (warning for a failure), so in
 * production it needs a handler of its own: `main` is fingers_crossed and writes only when a request
 * fails, which would drop every successful sign-in from the shipped log (#251).
 */
class AuditLogRoutingTest extends TestCase
{
    /** @var array<string, array<string, mixed>> */
    private array $handlers;

    protected function setUp(): void
    {
        $config = Yaml::parseFile(dirname(__DIR__, 3).'/config/packages/prod/monolog.yaml');
        $this->handlers = $config['monolog']['handlers'];
    }

    public function testTheBundleStillLogsToTheChannelTheConfigNames(): void
    {
        $this->assertSame('cwa_audit', AuditLogForwarder::CHANNEL);
    }

    public function testAuditEntriesGoStraightToStderrAtInfo(): void
    {
        $audit = $this->handlers['audit'];

        $this->assertSame('stream', $audit['type']);
        $this->assertSame('php://stderr', $audit['path']);
        $this->assertSame('info', $audit['level']);
        $this->assertSame([AuditLogForwarder::CHANNEL], $audit['channels']);
        $this->assertSame('app.monolog.formatter.redacting', $audit['formatter']);
    }

    public function testNoBufferingHandlerAlsoTakesTheAuditChannel(): void
    {
        foreach ($this->handlers as $name => $handler) {
            if ('audit' === $name || 'console' === $name || !isset($handler['type']) || 'fingers_crossed' !== $handler['type']) {
                continue;
            }
            $channels = $handler['channels'] ?? [];
            $this->assertContains('!'.AuditLogForwarder::CHANNEL, $channels, \sprintf('"%s" would buffer audit entries and write them again on a failing request.', $name));
        }
    }

    public function testAnAuditEntryKeepsWhatHappenedAndLosesTheEmailAddress(): void
    {
        $config = Yaml::parseFile(dirname(__DIR__, 3).'/config/packages/prod/monolog.yaml');
        $arguments = $config['services']['app.monolog.formatter.redacting']['arguments'];
        $formatter = new RedactingFormatter(new GoogleCloudLoggingFormatter(), $arguments['$sensitiveKeys'], $arguments['$patterns']);

        $line = $formatter->format(new LogRecord(
            new \DateTimeImmutable(),
            AuditLogForwarder::CHANNEL,
            Level::Warning,
            'Audit log: login failure',
            ['event' => 'login', 'outcome' => 'failure', 'actor_username' => 'someone@example.com', 'client_address' => '203.0.113.7'],
        ));

        $this->assertStringContainsString('"event":"login"', $line);
        $this->assertStringContainsString('"outcome":"failure"', $line);
        $this->assertStringContainsString('"channel":"cwa_audit"', $line);
        $this->assertStringNotContainsString('someone@example.com', $line);
    }
}
