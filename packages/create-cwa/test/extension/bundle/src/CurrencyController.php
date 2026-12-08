<?php

declare(strict_types=1);

namespace Acme\ShopBundle;

use Symfony\Component\HttpFoundation\Response;

class CurrencyController
{
    public function __invoke(string $currency): Response
    {
        return new Response($currency);
    }
}
