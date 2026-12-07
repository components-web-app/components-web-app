<?php

declare(strict_types=1);

namespace App\DataFixtures\Parts;

use ApiPlatform\Metadata\GetCollection;
use ApiPlatform\Metadata\IriConverterInterface;
use ApiPlatform\Metadata\UrlGeneratorInterface;
use App\Entity\BlogArticleData;
use App\Entity\HtmlContent;
use Silverback\ApiComponentsBundle\Entity\Component\Collection;
use Silverback\ApiComponentsBundle\Fixture\Builder\PageBuilder;
use Silverback\ApiComponentsBundle\Fixture\CwaFixtureBuilder;

class BlogScaffoldPart implements ScaffoldPartInterface
{
    public function __construct(private readonly IriConverterInterface $iriConverter) {}

    public static function getPriority(): int
    {
        return 50;
    }

    public function build(CwaFixtureBuilder $cwa, ScaffoldState $state): void
    {
        $articles = new Collection();
        $articles->setPerPage(6);
        $articles->uiComponent = 'CwaComponentCollectionUiBlogCards';
        $articles->setResourceIri($this->iriConverter->getIriFromResource(
            BlogArticleData::class,
            UrlGeneratorInterface::ABS_PATH,
            (new GetCollection())->withClass(BlogArticleData::class)
        ));

        $cwa->page('blog-articles', 'PrimaryPageTemplate', layout: 'main', route: '/blog-articles', routeName: 'blog-articles-page',
            configure: function (PageBuilder $p) use ($articles) {
                $p->title('Blog')->metaDescription('All articles');
                $p->group('primary')->add($articles);
            }
        );

        $cwa->page('blog-template', 'BlogArticlePage', layout: 'main', isTemplate: true,
            configure: function (PageBuilder $p) {
                $p->group('picture')->pageDataPosition(BlogArticleData::class, 'image');
                $p->group('text')->pageDataPosition(BlogArticleData::class, 'htmlContent');
            }
        );

        foreach (['First article', 'Second article', 'Third article'] as $title) {
            $text = new HtmlContent();
            $text->html = '<p>Sign in and press Edit to change this text.</p><h2>A heading</h2><p>Every article uses the same page template.</p>';
            $text->setPublishedAt(new \DateTime());
            $cwa->persist($text);

            $article = new BlogArticleData();
            $article->setTitle($title)->setMetaDescription($title);
            $article->htmlContent = $text;
            $cwa->pageData($article, template: 'blog-template', route: '/blog-articles/'.strtolower(str_replace(' ', '-', $title)));
        }
    }
}
