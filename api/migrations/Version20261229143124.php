<?php

declare(strict_types=1);

namespace DoctrineMigrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

final class Version20261229143124 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Bundle 2.0.0-beta.4: change history contributors, and idempotency keys';
    }

    public function up(Schema $schema): void
    {
        $this->addSql('CREATE TABLE _acb_change_history_contributor (username VARCHAR(255) DEFAULT NULL, id UUID NOT NULL, entry_id UUID NOT NULL, user_id UUID DEFAULT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE UNIQUE INDEX change_history_contributor_user ON _acb_change_history_contributor (entry_id, user_id)');
        $this->addSql('CREATE INDEX IDX_702114D5BA364942 ON _acb_change_history_contributor (entry_id)');
        $this->addSql('CREATE INDEX IDX_702114D5A76ED395 ON _acb_change_history_contributor (user_id)');
        $this->addSql('CREATE TABLE _acb_idempotency_key (idempotency_key VARCHAR(36) NOT NULL, owner VARCHAR(64) NOT NULL, fingerprint VARCHAR(64) NOT NULL, method VARCHAR(10) NOT NULL, path TEXT NOT NULL, resource_class VARCHAR(255) DEFAULT NULL, status VARCHAR(16) NOT NULL, lease_token VARCHAR(32) DEFAULT NULL, lease_expires_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL, response_status INT DEFAULT NULL, resource TEXT DEFAULT NULL, version INT DEFAULT NULL, created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, PRIMARY KEY (idempotency_key))');
        $this->addSql('CREATE INDEX idempotency_key_created_at ON _acb_idempotency_key (created_at)');
        $this->addSql('ALTER TABLE _acb_change_history_contributor ADD CONSTRAINT FK_702114D5BA364942 FOREIGN KEY (entry_id) REFERENCES _acb_change_history_entry (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_change_history_contributor ADD CONSTRAINT FK_702114D5A76ED395 FOREIGN KEY (user_id) REFERENCES "user" (id) ON DELETE SET NULL NOT DEFERRABLE');
    }
}
