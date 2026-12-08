<?php

declare(strict_types=1);

namespace Acme\ShopBundle\Entity;

use Doctrine\ORM\Mapping as ORM;

#[ORM\Entity]
#[ORM\Table(name: 'acme_order')]
class Order
{
    #[ORM\Id]
    #[ORM\Column]
    public int $id;
}
