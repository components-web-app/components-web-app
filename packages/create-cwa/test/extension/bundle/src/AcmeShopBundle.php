<?php

declare(strict_types=1);

namespace Acme\ShopBundle;

use Symfony\Component\Config\Definition\Configurator\DefinitionConfigurator;
use Symfony\Component\DependencyInjection\ContainerBuilder;
use Symfony\Component\DependencyInjection\Loader\Configurator\ContainerConfigurator;
use Symfony\Component\HttpKernel\Bundle\AbstractBundle;

class AcmeShopBundle extends AbstractBundle
{
    // Required, so Symfony only starts once the theme's settings are there.
    public function configure(DefinitionConfigurator $definition): void
    {
        $definition->rootNode()->children()->scalarNode('currency')->isRequired()->end()->end();
    }

    public function loadExtension(array $config, ContainerConfigurator $container, ContainerBuilder $builder): void
    {
        $builder->setParameter('acme_shop.currency', $config['currency']);
    }

    public function prependExtension(ContainerConfigurator $container, ContainerBuilder $builder): void
    {
        $builder->prependExtensionConfig('doctrine', ['orm' => ['mappings' => ['AcmeShop' => [
            'type' => 'attribute', 'is_bundle' => false, 'dir' => __DIR__ . '/Entity', 'prefix' => 'Acme\ShopBundle\Entity',
        ]]]]);
    }
}
