<?php

declare(strict_types=1);

namespace DoctrineMigrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

final class Version20261231112925 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Bundle 2.0.0-beta.6: idempotency keys store the response they replay';
    }

    public function up(Schema $schema): void
    {
        $this->addSql('ALTER TABLE _acb_idempotency_key ADD response_headers JSON DEFAULT NULL');
        $this->addSql('ALTER TABLE _acb_idempotency_key ADD response_body TEXT DEFAULT NULL');
        $this->addSql('ALTER TABLE _acb_idempotency_key ADD responded_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL');
    }
}
