<?php

declare(strict_types=1);

namespace DoctrineMigrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

final class Version20261216220037 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Bundle namespace Cwa\\ApiBundle: the change history stores resource class names';
    }

    public function up(Schema $schema): void
    {
        $this->addSql("UPDATE _acb_change_history_entry SET resource_class = REPLACE(resource_class, 'Silverback\\ApiComponentsBundle\\', 'Cwa\\ApiBundle\\') WHERE resource_class LIKE 'Silverback%'");
    }
}
