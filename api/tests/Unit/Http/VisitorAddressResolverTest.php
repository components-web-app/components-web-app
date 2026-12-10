<?php

declare(strict_types=1);

namespace App\Tests\Unit\Http;

use App\Http\VisitorAddressResolver;
use App\Http\VisitorIp;
use PHPUnit\Framework\TestCase;
use Symfony\Component\HttpFoundation\Request;

/**
 * The bundle counts sign-in and two-factor attempts per address from `client_address_resolver` (#251), so
 * behind Cloudflare it must be the visitor Caddy found (#225), never the edge that connected to the pod.
 */
class VisitorAddressResolverTest extends TestCase
{
    public function test_it_gives_the_visitor_caddy_found_not_the_connecting_edge(): void
    {
        $request = Request::create('/_api/login', 'POST', server: ['REMOTE_ADDR' => '172.70.1.1', 'CWA_VISITOR_IP' => '203.0.113.7']);

        self::assertSame('203.0.113.7', (new VisitorAddressResolver(new VisitorIp()))->resolve($request));
    }

    public function test_it_counts_an_unknown_proxy_by_its_own_address(): void
    {
        $request = Request::create('/_api/login', 'POST', server: ['REMOTE_ADDR' => '10.0.0.5', 'CWA_VISITOR_IP' => '198.51.100.4 203.0.113.7']);

        self::assertSame('198.51.100.4', (new VisitorAddressResolver(new VisitorIp()))->resolve($request));
    }

    public function test_without_caddy_it_falls_back_to_the_client_address(): void
    {
        $request = Request::create('/_api/login', 'POST', server: ['REMOTE_ADDR' => '192.0.2.9']);

        self::assertSame('192.0.2.9', (new VisitorAddressResolver(new VisitorIp()))->resolve($request));
    }
}
