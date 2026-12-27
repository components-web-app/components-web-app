<?php

declare(strict_types=1);

namespace DoctrineMigrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

final class Version20261226123500 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Bundle 2.0.0-beta.2: collaboration states record the version they belong to';
    }

    public function up(Schema $schema): void
    {
        $this->addSql('ALTER TABLE _acb_collaboration_state ADD for_version INT DEFAULT NULL');
    }
}
