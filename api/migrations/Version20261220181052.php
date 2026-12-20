<?php

declare(strict_types=1);

namespace DoctrineMigrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

final class Version20261220181052 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'The bin for components removed from a page (bundle 2.0.0-alpha.77)';
    }

    public function up(Schema $schema): void
    {
        $this->addSql('ALTER TABLE _acb_component_position ADD deleted_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL');
        $this->addSql('ALTER TABLE _acb_component_position ADD deleted_from_id UUID DEFAULT NULL');
        $this->addSql('ALTER TABLE _acb_component_position ALTER component_group_id DROP NOT NULL');
        $this->addSql('ALTER TABLE _acb_component_position ADD CONSTRAINT FK_D6FC27962249636C FOREIGN KEY (deleted_from_id) REFERENCES _acb_component_group (id) ON DELETE SET NULL NOT DEFERRABLE');
        $this->addSql('CREATE INDEX component_position_deleted_at ON _acb_component_position (deleted_at)');
        $this->addSql('CREATE INDEX IDX_D6FC27962249636C ON _acb_component_position (deleted_from_id)');
    }
}
