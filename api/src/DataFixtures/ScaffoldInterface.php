<?php

declare(strict_types=1);

namespace App\DataFixtures;

use Silverback\ApiComponentsBundle\Fixture\CwaFixtureBuilder;
use Symfony\Component\DependencyInjection\Attribute\AutoconfigureTag;

/** Pages that replace the starter home page in AppScaffold, such as a theme's. */
#[AutoconfigureTag('app.scaffold')]
interface ScaffoldInterface
{
    public function build(CwaFixtureBuilder $cwa): void;
}
