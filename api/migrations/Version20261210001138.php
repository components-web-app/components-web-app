<?php

declare(strict_types=1);

namespace DoctrineMigrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

/**
 * Auto-generated Migration: Please modify to your needs!
 */
final class Version20261210001138 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Bundle 2.0.0-alpha.53 security stack: assistant sign-in, change history, audit log, two-factor, SSO, session control, live-until (#251)';
    }

    public function up(Schema $schema): void
    {
        // this up() migration is auto-generated, please modify it to your needs
        $this->addSql('CREATE TABLE _acb_assistant_allowed_host (host VARCHAR(255) NOT NULL, id UUID NOT NULL, user_id UUID NOT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE UNIQUE INDEX assistant_allowed_host_user_host ON _acb_assistant_allowed_host (user_id, host)');
        $this->addSql('CREATE INDEX IDX_C68F32AA76ED395 ON _acb_assistant_allowed_host (user_id)');
        $this->addSql('CREATE TABLE _acb_assistant_authorization_request (is_refused BOOLEAN NOT NULL, decided_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL, id VARCHAR(43) NOT NULL, secret_hash VARCHAR(64) NOT NULL, client_id VARCHAR(255) NOT NULL, client_name VARCHAR(100) NOT NULL, client_host VARCHAR(255) NOT NULL, redirect_uri VARCHAR(1000) NOT NULL, redirect_host VARCHAR(255) NOT NULL, code_challenge VARCHAR(43) NOT NULL, state TEXT DEFAULT NULL, resource VARCHAR(255) NOT NULL, expires_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE INDEX assistant_request_expires_at ON _acb_assistant_authorization_request (expires_at)');
        $this->addSql('CREATE TABLE _acb_assistant_connection (last_used_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL, live_changes BOOLEAN DEFAULT false NOT NULL, client_name VARCHAR(100) NOT NULL, client_host VARCHAR(255) NOT NULL, redirect_host VARCHAR(255) NOT NULL, redirect_uri VARCHAR(1000) NOT NULL, resource VARCHAR(255) NOT NULL, created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, id UUID NOT NULL, user_id UUID NOT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE INDEX IDX_66A2C61CA76ED395 ON _acb_assistant_connection (user_id)');
        $this->addSql('CREATE TABLE _acb_assistant_credential (hash VARCHAR(64) NOT NULL, used_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL, type VARCHAR(16) NOT NULL, expires_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, connection_id UUID NOT NULL, PRIMARY KEY (hash))');
        $this->addSql('CREATE INDEX assistant_credential_expires_at ON _acb_assistant_credential (expires_at)');
        $this->addSql('CREATE INDEX IDX_4A2AA831DD03F01 ON _acb_assistant_credential (connection_id)');
        $this->addSql('CREATE TABLE _acb_attempt_counter (attempt_key VARCHAR(64) NOT NULL, attempt_count INT NOT NULL, window_start TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, PRIMARY KEY (attempt_key))');
        $this->addSql('CREATE INDEX attempt_counter_window_start ON _acb_attempt_counter (window_start)');
        $this->addSql('CREATE TABLE _acb_audit_log_entry (id VARCHAR(36) NOT NULL, sequence BIGINT NOT NULL, created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, event VARCHAR(64) NOT NULL, outcome VARCHAR(16) NOT NULL, reason VARCHAR(64) DEFAULT NULL, actor_id VARCHAR(36) DEFAULT NULL, actor_username VARCHAR(255) DEFAULT NULL, assistant_id VARCHAR(36) DEFAULT NULL, assistant_name VARCHAR(100) DEFAULT NULL, target_iri VARCHAR(500) DEFAULT NULL, target_type VARCHAR(100) DEFAULT NULL, client_address VARCHAR(45) DEFAULT NULL, user_agent VARCHAR(255) DEFAULT NULL, attempt_fingerprint VARCHAR(64) DEFAULT NULL, target_label VARCHAR(255) DEFAULT NULL, source VARCHAR(16) NOT NULL, impersonator_id VARCHAR(36) DEFAULT NULL, impersonator_username VARCHAR(255) DEFAULT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE INDEX audit_log_sequence ON _acb_audit_log_entry (sequence)');
        $this->addSql('CREATE INDEX audit_log_created ON _acb_audit_log_entry (created_at)');
        $this->addSql('CREATE INDEX audit_log_actor ON _acb_audit_log_entry (actor_id, sequence)');
        $this->addSql('CREATE INDEX audit_log_target ON _acb_audit_log_entry (target_iri, sequence)');
        $this->addSql('CREATE INDEX audit_log_event ON _acb_audit_log_entry (event, sequence)');
        $this->addSql('CREATE INDEX audit_log_outcome ON _acb_audit_log_entry (outcome, sequence)');
        $this->addSql('CREATE TABLE _acb_change_history_entry (resource_iri VARCHAR(500) NOT NULL, resource_id VARCHAR(255) DEFAULT NULL, resource_class VARCHAR(255) NOT NULL, kind VARCHAR(20) NOT NULL, label VARCHAR(255) DEFAULT NULL, username VARCHAR(255) DEFAULT NULL, agent_id VARCHAR(36) DEFAULT NULL, agent_name VARCHAR(100) DEFAULT NULL, before_data JSON DEFAULT NULL, after_data JSON DEFAULT NULL, restored_from JSON DEFAULT NULL, change_count INT DEFAULT 1 NOT NULL, sequence BIGINT NOT NULL, created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, modified_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, id UUID NOT NULL, user_id UUID DEFAULT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE INDEX change_history_resource ON _acb_change_history_entry (resource_iri, sequence)');
        $this->addSql('CREATE INDEX change_history_sequence ON _acb_change_history_entry (sequence)');
        $this->addSql('CREATE INDEX change_history_resource_class ON _acb_change_history_entry (resource_class)');
        $this->addSql('CREATE INDEX change_history_modified ON _acb_change_history_entry (modified_at)');
        $this->addSql('CREATE INDEX IDX_3E71F1EEA76ED395 ON _acb_change_history_entry (user_id)');
        $this->addSql('CREATE TABLE _acb_sso_authorization_request (state_hash VARCHAR(64) NOT NULL, provider VARCHAR(32) NOT NULL, purpose VARCHAR(16) NOT NULL, code_verifier TEXT NOT NULL, nonce VARCHAR(64) NOT NULL, redirect_path TEXT NOT NULL, user_id VARCHAR(36) DEFAULT NULL, expires_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, PRIMARY KEY (state_hash))');
        $this->addSql('CREATE INDEX sso_authorization_request_expires_at ON _acb_sso_authorization_request (expires_at)');
        $this->addSql('CREATE TABLE _acb_sso_identity (email_address VARCHAR(255) DEFAULT NULL, last_used_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL, auto_linked BOOLEAN DEFAULT false NOT NULL, provider VARCHAR(32) NOT NULL, subject VARCHAR(255) NOT NULL, created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, id UUID NOT NULL, user_id UUID NOT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE UNIQUE INDEX sso_identity_subject ON _acb_sso_identity (provider, subject)');
        $this->addSql('CREATE UNIQUE INDEX sso_identity_user_provider ON _acb_sso_identity (user_id, provider)');
        $this->addSql('CREATE INDEX IDX_74FD24ACA76ED395 ON _acb_sso_identity (user_id)');
        $this->addSql('CREATE TABLE _acb_two_factor_passkey (last_used_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL, last_challenge_at BIGINT DEFAULT NULL, name VARCHAR(64) NOT NULL, credential_id TEXT NOT NULL, public_key TEXT NOT NULL, user_handle VARCHAR(64) NOT NULL, aaguid VARCHAR(36) NOT NULL, transports JSON NOT NULL, sign_count BIGINT NOT NULL, backup_eligible BOOLEAN DEFAULT NULL, backup_status BOOLEAN DEFAULT NULL, uv_initialized BOOLEAN DEFAULT NULL, created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, id UUID NOT NULL, user_id UUID NOT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE INDEX IDX_78E42ACA76ED395 ON _acb_two_factor_passkey (user_id)');
        $this->addSql('CREATE TABLE _acb_two_factor_recovery_code (hash VARCHAR(64) NOT NULL, created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, user_id UUID NOT NULL, PRIMARY KEY (hash))');
        $this->addSql('CREATE INDEX IDX_9A6F9D40A76ED395 ON _acb_two_factor_recovery_code (user_id)');
        $this->addSql('ALTER TABLE _acb_assistant_allowed_host ADD CONSTRAINT FK_C68F32AA76ED395 FOREIGN KEY (user_id) REFERENCES "user" (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_assistant_connection ADD CONSTRAINT FK_66A2C61CA76ED395 FOREIGN KEY (user_id) REFERENCES "user" (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_assistant_credential ADD CONSTRAINT FK_4A2AA831DD03F01 FOREIGN KEY (connection_id) REFERENCES _acb_assistant_connection (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_change_history_entry ADD CONSTRAINT FK_3E71F1EEA76ED395 FOREIGN KEY (user_id) REFERENCES "user" (id) ON DELETE SET NULL NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_sso_identity ADD CONSTRAINT FK_74FD24ACA76ED395 FOREIGN KEY (user_id) REFERENCES "user" (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_two_factor_passkey ADD CONSTRAINT FK_78E42ACA76ED395 FOREIGN KEY (user_id) REFERENCES "user" (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_two_factor_recovery_code ADD CONSTRAINT FK_9A6F9D40A76ED395 FOREIGN KEY (user_id) REFERENCES "user" (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_route ADD live_until TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL');
        $this->addSql('ALTER TABLE refresh_token ADD last_activity_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL');
        $this->addSql('ALTER TABLE "user" ADD idle_timeout_minutes INT DEFAULT NULL');
        $this->addSql('ALTER TABLE "user" ADD two_factor_enabled BOOLEAN DEFAULT false NOT NULL');
        $this->addSql('ALTER TABLE "user" ADD two_factor_secret VARCHAR(255) DEFAULT NULL');
        $this->addSql('ALTER TABLE "user" ADD two_factor_last_totp_step INT DEFAULT NULL');
        $this->addSql('ALTER TABLE "user" ADD two_factor_stamp INT DEFAULT 0 NOT NULL');
        $this->addSql('ALTER TABLE "user" ADD sso_only BOOLEAN DEFAULT false NOT NULL');
    }

}
