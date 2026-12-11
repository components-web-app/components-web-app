<?php

declare(strict_types=1);

namespace DoctrineMigrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

/**
 * Auto-generated Migration: Please modify to your needs!
 */
final class Version20261211003757 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Unique usernames and email addresses (api-components-bundle 2.0.0-alpha.61)';
    }

    public function up(Schema $schema): void
    {
        // this up() migration is auto-generated, please modify it to your needs
        $this->addSql('CREATE UNIQUE INDEX user_username ON "user" (username)');
        $this->addSql('CREATE UNIQUE INDEX user_email_address ON "user" (email_address)');
    }
}
