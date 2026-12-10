<?php

declare(strict_types=1);

namespace App\Tests\Functional;

use App\DataFixtures\UsersFixture;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Contracts\HttpClient\ResponseInterface;

/**
 * security.yaml's part of the bundle's security stack (#251): which firewall answers the assistant's
 * endpoint, and which sign-in steps reach the bundle before the visitor has a JWT. The `main`
 * firewall's own refusal is "JWT Token not found", so a test that sees it knows a rule is missing.
 */
class SecurityStackTest extends FunctionalTestCase
{
    private const string MAIN_FIREWALL_REFUSAL = 'JWT Token not found';

    public function test_an_unsigned_assistant_call_is_answered_by_the_assistant_firewall(): void
    {
        $response = $this->request('POST', '/_api/mcp', ['json' => ['jsonrpc' => '2.0', 'id' => 1, 'method' => 'tools/list']]);

        self::assertResponseStatusCodeSame(401);
        self::assertStringContainsString('resource_metadata=', $response->getHeaders(false)['www-authenticate'][0] ?? '');
        self::assertStringNotContainsString(self::MAIN_FIREWALL_REFUSAL, $response->getContent(false));
    }

    public function test_the_assistant_token_endpoint_reaches_the_bundle_anonymously(): void
    {
        $response = $this->request('POST', '/_api/_/assistant_oauth/token', [
            'headers' => ['Content-Type' => 'application/x-www-form-urlencoded'],
            'body' => 'grant_type=authorization_code',
        ]);

        // An OAuth error from the bundle's server, whichever parameter it objects to first.
        self::assertResponseStatusCodeSame(400);
        self::assertStringContainsString('"error":', $response->getContent(false));
    }

    public function test_the_assistant_authorize_endpoint_reaches_the_bundle_anonymously(): void
    {
        $response = $this->request('GET', '/_api/_/assistant_oauth/authorize?response_type=code');

        self::assertResponseStatusCodeSame(400);
        self::assertStringNotContainsString(self::MAIN_FIREWALL_REFUSAL, $response->getContent(false));
    }

    public function test_an_anonymous_two_factor_step_reaches_the_bundle(): void
    {
        $response = $this->request('POST', '/_api/2fa/verify', ['json' => []]);

        self::assertResponseStatusCodeSame(401);
        self::assertStringNotContainsString(self::MAIN_FIREWALL_REFUSAL, $response->getContent(false));
    }

    public function test_the_fixture_admin_signs_in_with_a_password_while_two_factor_is_off(): void
    {
        $this->loadAdmin();

        $this->request('POST', '/_api/login', ['json' => ['username' => 'admin', 'password' => 'admin']]);

        self::assertResponseStatusCodeSame(204);
    }

    public function test_the_fixture_admin_is_asked_to_enrol_while_two_factor_is_enforced(): void
    {
        $this->loadAdmin();
        $_SERVER['TWO_FACTOR_ENFORCED'] = $_ENV['TWO_FACTOR_ENFORCED'] = 'true';
        try {
            static::ensureKernelShutdown();
            $response = $this->request('POST', '/_api/login', ['json' => ['username' => 'admin', 'password' => 'admin']]);
        } finally {
            $_SERVER['TWO_FACTOR_ENFORCED'] = $_ENV['TWO_FACTOR_ENFORCED'] = 'false';
        }

        self::assertResponseStatusCodeSame(403);
        self::assertStringContainsString('two_factor_enrolment_required', $response->getContent(false));
    }

    private function loadAdmin(): void
    {
        $manager = self::getContainer()->get('doctrine')->getManager();
        \assert($manager instanceof EntityManagerInterface);
        self::getContainer()->get(UsersFixture::class)->load($manager);
    }

    /** @param array<string, mixed> $options */
    private function request(string $method, string $path, array $options = []): ResponseInterface
    {
        $options['headers'] = ($options['headers'] ?? []) + ['Accept' => 'application/json', 'Content-Type' => 'application/json'];

        return static::createClient()->request($method, $path, $options);
    }
}
