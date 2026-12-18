<?php

declare(strict_types=1);

namespace DoctrineMigrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

final class Version20261218104645 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Bundle namespace Cwa\\ApiBundle: forms store their form type class name';
    }

    public function up(Schema $schema): void
    {
        $this->addSql("UPDATE _acb_form SET form_type = REPLACE(form_type, 'Silverback\\ApiComponentsBundle\\', 'Cwa\\ApiBundle\\') WHERE form_type LIKE 'Silverback%'");
    }
}
