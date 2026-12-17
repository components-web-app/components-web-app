<?php

declare(strict_types=1);

namespace App\DataFixtures;

use Cwa\ApiBundle\Fixture\AbstractCwaScaffold;
use Cwa\ApiBundle\Fixture\Builder\PageBuilder;
use Cwa\ApiBundle\Fixture\CwaFixtureBuilder;
use Symfony\Component\DependencyInjection\Attribute\AutowireIterator;

class AppScaffold extends AbstractCwaScaffold
{
    /** @param iterable<ScaffoldInterface> $scaffolds */
    public function __construct(
        CwaFixtureBuilder $cwa,
        #[AutowireIterator('app.scaffold')]
        private readonly iterable $scaffolds,
    ) {
        parent::__construct($cwa);
    }

    public function build(CwaFixtureBuilder $cwa): void
    {
        $replaced = false;
        foreach ($this->scaffolds as $scaffold) {
            $scaffold->build($cwa);
            $replaced = true;
        }
        if ($replaced) {
            return;
        }

        $cwa->layout('main', 'Simple');
        $cwa->page('home', 'SimplePage', layout: 'main', route: '/', routeName: 'home-page',
            configure: function (PageBuilder $page) {
                $page->title('Welcome to CWA')->metaDescription('A new CWA website');
                $page->group('primary');
            }
        );
    }
}
