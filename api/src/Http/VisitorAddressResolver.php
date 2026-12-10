<?php

declare(strict_types=1);

namespace App\Http;

use Silverback\ApiComponentsBundle\Security\ClientAddressResolverInterface;
use Symfony\Component\HttpFoundation\Request;

/** The visitor's address for the bundle's sign-in and two-factor limits, never a Cloudflare edge's (#225). */
final readonly class VisitorAddressResolver implements ClientAddressResolverInterface
{
    public function __construct(private VisitorIp $visitorIp)
    {
    }

    public function resolve(Request $request): ?string
    {
        return $this->visitorIp->of($request);
    }
}
