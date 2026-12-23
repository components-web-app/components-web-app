<?php

declare(strict_types=1);

namespace DoctrineMigrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

/**
 * The template's schema at 2.0.0-beta.1, from the entities, for new projects. It keeps the first alpha migration's
 * version so it sorts before every theme's migration, and databases that followed the alpha history have nothing to run.
 */
final class Version20260620002745 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Baseline: the whole CWA schema at 2.0.0-beta.1, replacing the alpha migrations (#192). Existing sites keep their own files and never copy this one.';
    }

    public function up(Schema $schema): void
    {
        $this->addSql('CREATE TABLE _acb_abstract_component (id UUID NOT NULL, ui_component VARCHAR(255) DEFAULT NULL, ui_class_names JSON DEFAULT NULL, resource_version INT DEFAULT 1 NOT NULL, dtype VARCHAR(255) NOT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE TABLE _acb_abstract_component_component_group (abstract_component_id UUID NOT NULL, component_group_id UUID NOT NULL, PRIMARY KEY (abstract_component_id, component_group_id))');
        $this->addSql('CREATE INDEX IDX_8217637E71C016CE ON _acb_abstract_component_component_group (abstract_component_id)');
        $this->addSql('CREATE INDEX IDX_8217637EBC564DAA ON _acb_abstract_component_component_group (component_group_id)');
        $this->addSql('CREATE TABLE _acb_abstract_page_data (is_reachable_without_route BOOLEAN DEFAULT false NOT NULL, title VARCHAR(255) DEFAULT NULL, meta_description VARCHAR(255) DEFAULT NULL, id UUID NOT NULL, created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, modified_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, resource_version INT DEFAULT 1 NOT NULL, route_id UUID DEFAULT NULL, parent_page_id UUID DEFAULT NULL, parent_page_data_id UUID DEFAULT NULL, page_id UUID NOT NULL, dtype VARCHAR(255) NOT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE UNIQUE INDEX UNIQ_2D7554F734ECB4E6 ON _acb_abstract_page_data (route_id)');
        $this->addSql('CREATE INDEX IDX_2D7554F77E0E17A2 ON _acb_abstract_page_data (parent_page_id)');
        $this->addSql('CREATE INDEX IDX_2D7554F79DFB1787 ON _acb_abstract_page_data (parent_page_data_id)');
        $this->addSql('CREATE INDEX IDX_2D7554F7C4663E4 ON _acb_abstract_page_data (page_id)');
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
        $this->addSql('CREATE TABLE _acb_collaboration_state (field VARCHAR(255) DEFAULT NULL, state TEXT DEFAULT NULL, html_hash VARCHAR(255) DEFAULT NULL, id UUID NOT NULL, resource_version INT DEFAULT 1 NOT NULL, component_id UUID DEFAULT NULL, page_data_id UUID DEFAULT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE UNIQUE INDEX collaboration_state_component_field ON _acb_collaboration_state (component_id, field)');
        $this->addSql('CREATE UNIQUE INDEX collaboration_state_page_data_field ON _acb_collaboration_state (page_data_id, field)');
        $this->addSql('CREATE INDEX IDX_D2BD20A3E2ABAFFF ON _acb_collaboration_state (component_id)');
        $this->addSql('CREATE INDEX IDX_D2BD20A3CD954AA9 ON _acb_collaboration_state (page_data_id)');
        $this->addSql('CREATE TABLE _acb_collection (resource_class VARCHAR(255) DEFAULT NULL, per_page INT DEFAULT NULL, default_query_parameters JSON DEFAULT NULL, id UUID NOT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE TABLE _acb_component_group (reference VARCHAR(255) NOT NULL, location VARCHAR(255) NOT NULL, allowed_components JSON DEFAULT NULL, allowed_component_ui JSON DEFAULT NULL, max_components INT DEFAULT NULL, id UUID NOT NULL, created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, modified_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE UNIQUE INDEX UNIQ_83287552AEA34913 ON _acb_component_group (reference)');
        $this->addSql('CREATE TABLE _acb_component_position (page_data_property VARCHAR(255) DEFAULT NULL, page_data_class VARCHAR(255) DEFAULT NULL, sort_value INT NOT NULL, deleted_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL, id UUID NOT NULL, created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, modified_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, component_group_id UUID DEFAULT NULL, component_id UUID DEFAULT NULL, deleted_from_id UUID DEFAULT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE INDEX component_position_deleted_at ON _acb_component_position (deleted_at)');
        $this->addSql('CREATE INDEX IDX_D6FC2796BC564DAA ON _acb_component_position (component_group_id)');
        $this->addSql('CREATE INDEX IDX_D6FC2796E2ABAFFF ON _acb_component_position (component_id)');
        $this->addSql('CREATE INDEX IDX_D6FC27962249636C ON _acb_component_position (deleted_from_id)');
        $this->addSql('CREATE TABLE _acb_form (form_type VARCHAR(255) NOT NULL, created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, modified_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, id UUID NOT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE TABLE _acb_imagine_cached_file_metadata (path VARCHAR(255) NOT NULL, mime_type VARCHAR(255) NOT NULL, file_size INT NOT NULL, width INT DEFAULT NULL, height INT DEFAULT NULL, filter VARCHAR(255) DEFAULT \'\' NOT NULL, id UUID NOT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE UNIQUE INDEX unique_cache_item ON _acb_imagine_cached_file_metadata (path, filter)');
        $this->addSql('CREATE TABLE _acb_layout (reference VARCHAR(255) NOT NULL, id UUID NOT NULL, ui_component VARCHAR(255) DEFAULT NULL, ui_class_names JSON DEFAULT NULL, created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, modified_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE TABLE _acb_layout_component_group (layout_id UUID NOT NULL, component_group_id UUID NOT NULL, PRIMARY KEY (layout_id, component_group_id))');
        $this->addSql('CREATE INDEX IDX_5AAA48748C22AA1A ON _acb_layout_component_group (layout_id)');
        $this->addSql('CREATE INDEX IDX_5AAA4874BC564DAA ON _acb_layout_component_group (component_group_id)');
        $this->addSql('CREATE TABLE _acb_orphaned_file_report (id SMALLINT NOT NULL, generated_at VARCHAR(32) NOT NULL, orphaned_files JSON NOT NULL, missing_files JSON NOT NULL, unknown_files JSON NOT NULL, invalid_files JSON NOT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE TABLE _acb_orphaned_resource_report (id SMALLINT NOT NULL, generated_at VARCHAR(32) NOT NULL, component_groups JSON NOT NULL, component_positions JSON NOT NULL, components JSON NOT NULL, last_notified JSON DEFAULT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE TABLE _acb_page (is_reachable_without_route BOOLEAN DEFAULT false NOT NULL, title VARCHAR(255) DEFAULT NULL, meta_description VARCHAR(255) DEFAULT NULL, id UUID NOT NULL, created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, modified_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, reference VARCHAR(255) DEFAULT NULL, is_template BOOLEAN NOT NULL, ui_component VARCHAR(255) DEFAULT NULL, ui_class_names JSON DEFAULT NULL, route_id UUID DEFAULT NULL, parent_page_id UUID DEFAULT NULL, parent_page_data_id UUID DEFAULT NULL, layout_id UUID DEFAULT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE UNIQUE INDEX UNIQ_27CCF323AEA34913 ON _acb_page (reference)');
        $this->addSql('CREATE UNIQUE INDEX UNIQ_27CCF32334ECB4E6 ON _acb_page (route_id)');
        $this->addSql('CREATE INDEX IDX_27CCF3237E0E17A2 ON _acb_page (parent_page_id)');
        $this->addSql('CREATE INDEX IDX_27CCF3239DFB1787 ON _acb_page (parent_page_data_id)');
        $this->addSql('CREATE INDEX IDX_27CCF3238C22AA1A ON _acb_page (layout_id)');
        $this->addSql('CREATE TABLE _acb_page_component_group (page_id UUID NOT NULL, component_group_id UUID NOT NULL, PRIMARY KEY (page_id, component_group_id))');
        $this->addSql('CREATE INDEX IDX_9E7E5D75C4663E4 ON _acb_page_component_group (page_id)');
        $this->addSql('CREATE INDEX IDX_9E7E5D75BC564DAA ON _acb_page_component_group (component_group_id)');
        $this->addSql('CREATE TABLE _acb_route (route VARCHAR(255) NOT NULL, name VARCHAR(255) NOT NULL, live_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT CURRENT_TIMESTAMP, live_until TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL, id UUID NOT NULL, created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, modified_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, redirect UUID DEFAULT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE UNIQUE INDEX UNIQ_9BFEB7862C42079 ON _acb_route (route)');
        $this->addSql('CREATE UNIQUE INDEX UNIQ_9BFEB7865E237E06 ON _acb_route (name)');
        $this->addSql('CREATE INDEX IDX_9BFEB786C30C9E2B ON _acb_route (redirect)');
        $this->addSql('CREATE TABLE _acb_site_config_parameter (key VARCHAR(255) NOT NULL, value JSON DEFAULT NULL, PRIMARY KEY (key))');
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
        $this->addSql('CREATE TABLE redis_watch_state (id SMALLINT NOT NULL, redis_run_id VARCHAR(64) DEFAULT NULL, last_ok_at TIMESTAMP(0) WITH TIME ZONE DEFAULT NULL, down_since TIMESTAMP(0) WITH TIME ZONE DEFAULT NULL, down_reason TEXT DEFAULT NULL, down_notified BOOLEAN NOT NULL, recovery_email TEXT DEFAULT NULL, edge_purge_pending BOOLEAN NOT NULL, checked_at TIMESTAMP(0) WITH TIME ZONE DEFAULT NULL, release_revision VARCHAR(32) DEFAULT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE TABLE refresh_token (created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, expired_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, version INT DEFAULT 1 NOT NULL, session_id VARCHAR(32) DEFAULT NULL, last_activity_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL, id UUID NOT NULL, user_id UUID NOT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE UNIQUE INDEX UNIQ_C74F2195613FECDF ON refresh_token (session_id)');
        $this->addSql('CREATE INDEX IDX_C74F2195A76ED395 ON refresh_token (user_id)');
        $this->addSql('CREATE TABLE "user" (username VARCHAR(255) NOT NULL, email_address VARCHAR(255) NOT NULL, roles JSON NOT NULL, enabled BOOLEAN NOT NULL, password VARCHAR(255) NOT NULL, new_password_confirmation_token VARCHAR(255) DEFAULT NULL, password_requested_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL, password_updated_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL, new_email_address VARCHAR(255) DEFAULT NULL, new_email_verification_token VARCHAR(255) DEFAULT NULL, new_email_address_change_requested_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL, email_address_verified BOOLEAN NOT NULL, email_address_verify_token VARCHAR(255) DEFAULT NULL, email_last_updated_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL, email_address_verification_requested_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL, admin_preferences JSON DEFAULT NULL, idle_timeout_minutes INT DEFAULT NULL, two_factor_enabled BOOLEAN DEFAULT false NOT NULL, two_factor_secret VARCHAR(255) DEFAULT NULL, two_factor_last_totp_step INT DEFAULT NULL, two_factor_stamp INT DEFAULT 0 NOT NULL, two_factor_setup_skipped_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL, sso_only BOOLEAN DEFAULT false NOT NULL, id UUID NOT NULL, created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, modified_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL, PRIMARY KEY (id))');
        $this->addSql('CREATE UNIQUE INDEX user_username ON "user" (username)');
        $this->addSql('CREATE UNIQUE INDEX user_email_address ON "user" (email_address)');
        $this->addSql('ALTER TABLE _acb_abstract_component_component_group ADD CONSTRAINT FK_8217637E71C016CE FOREIGN KEY (abstract_component_id) REFERENCES _acb_abstract_component (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_abstract_component_component_group ADD CONSTRAINT FK_8217637EBC564DAA FOREIGN KEY (component_group_id) REFERENCES _acb_component_group (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_abstract_page_data ADD CONSTRAINT FK_2D7554F734ECB4E6 FOREIGN KEY (route_id) REFERENCES _acb_route (id) ON DELETE SET NULL NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_abstract_page_data ADD CONSTRAINT FK_2D7554F77E0E17A2 FOREIGN KEY (parent_page_id) REFERENCES _acb_page (id) ON DELETE SET NULL NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_abstract_page_data ADD CONSTRAINT FK_2D7554F79DFB1787 FOREIGN KEY (parent_page_data_id) REFERENCES _acb_abstract_page_data (id) ON DELETE SET NULL NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_abstract_page_data ADD CONSTRAINT FK_2D7554F7C4663E4 FOREIGN KEY (page_id) REFERENCES _acb_page (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_assistant_allowed_host ADD CONSTRAINT FK_C68F32AA76ED395 FOREIGN KEY (user_id) REFERENCES "user" (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_assistant_connection ADD CONSTRAINT FK_66A2C61CA76ED395 FOREIGN KEY (user_id) REFERENCES "user" (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_assistant_credential ADD CONSTRAINT FK_4A2AA831DD03F01 FOREIGN KEY (connection_id) REFERENCES _acb_assistant_connection (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_change_history_entry ADD CONSTRAINT FK_3E71F1EEA76ED395 FOREIGN KEY (user_id) REFERENCES "user" (id) ON DELETE SET NULL NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_collaboration_state ADD CONSTRAINT FK_D2BD20A3E2ABAFFF FOREIGN KEY (component_id) REFERENCES _acb_abstract_component (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_collaboration_state ADD CONSTRAINT FK_D2BD20A3CD954AA9 FOREIGN KEY (page_data_id) REFERENCES _acb_abstract_page_data (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_collection ADD CONSTRAINT FK_9FC12AB6BF396750 FOREIGN KEY (id) REFERENCES _acb_abstract_component (id) ON DELETE CASCADE');
        $this->addSql('ALTER TABLE _acb_component_position ADD CONSTRAINT FK_D6FC2796BC564DAA FOREIGN KEY (component_group_id) REFERENCES _acb_component_group (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_component_position ADD CONSTRAINT FK_D6FC2796E2ABAFFF FOREIGN KEY (component_id) REFERENCES _acb_abstract_component (id) ON DELETE SET NULL NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_component_position ADD CONSTRAINT FK_D6FC27962249636C FOREIGN KEY (deleted_from_id) REFERENCES _acb_component_group (id) ON DELETE SET NULL NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_form ADD CONSTRAINT FK_614EB84CBF396750 FOREIGN KEY (id) REFERENCES _acb_abstract_component (id) ON DELETE CASCADE');
        $this->addSql('ALTER TABLE _acb_layout_component_group ADD CONSTRAINT FK_5AAA48748C22AA1A FOREIGN KEY (layout_id) REFERENCES _acb_layout (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_layout_component_group ADD CONSTRAINT FK_5AAA4874BC564DAA FOREIGN KEY (component_group_id) REFERENCES _acb_component_group (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_page ADD CONSTRAINT FK_27CCF32334ECB4E6 FOREIGN KEY (route_id) REFERENCES _acb_route (id) ON DELETE SET NULL NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_page ADD CONSTRAINT FK_27CCF3237E0E17A2 FOREIGN KEY (parent_page_id) REFERENCES _acb_page (id) ON DELETE SET NULL NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_page ADD CONSTRAINT FK_27CCF3239DFB1787 FOREIGN KEY (parent_page_data_id) REFERENCES _acb_abstract_page_data (id) ON DELETE SET NULL NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_page ADD CONSTRAINT FK_27CCF3238C22AA1A FOREIGN KEY (layout_id) REFERENCES _acb_layout (id) ON DELETE SET NULL NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_page_component_group ADD CONSTRAINT FK_9E7E5D75C4663E4 FOREIGN KEY (page_id) REFERENCES _acb_page (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_page_component_group ADD CONSTRAINT FK_9E7E5D75BC564DAA FOREIGN KEY (component_group_id) REFERENCES _acb_component_group (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_route ADD CONSTRAINT FK_9BFEB786C30C9E2B FOREIGN KEY (redirect) REFERENCES _acb_route (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_sso_identity ADD CONSTRAINT FK_74FD24ACA76ED395 FOREIGN KEY (user_id) REFERENCES "user" (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_two_factor_passkey ADD CONSTRAINT FK_78E42ACA76ED395 FOREIGN KEY (user_id) REFERENCES "user" (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE _acb_two_factor_recovery_code ADD CONSTRAINT FK_9A6F9D40A76ED395 FOREIGN KEY (user_id) REFERENCES "user" (id) ON DELETE CASCADE NOT DEFERRABLE');
        $this->addSql('ALTER TABLE refresh_token ADD CONSTRAINT FK_C74F2195A76ED395 FOREIGN KEY (user_id) REFERENCES "user" (id) ON DELETE CASCADE NOT DEFERRABLE');
    }
}
