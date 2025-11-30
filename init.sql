create sequence uptime_checks_check_id_seq;

alter sequence uptime_checks_check_id_seq owner to postgres;

create sequence ssl_checks_ssl_check_id_seq;

alter sequence ssl_checks_ssl_check_id_seq owner to postgres;

create sequence notifications_notification_id_seq;

alter sequence notifications_notification_id_seq owner to postgres;

create sequence notifications_notification_id_seq1;

alter sequence notifications_notification_id_seq1 owner to postgres;

create table user_roles
(
    role_key     varchar(50)  not null
        primary key,
    display_name varchar(100) not null,
    created_at   timestamp with time zone default CURRENT_TIMESTAMP
);

alter table user_roles
    owner to postgres;

create table service_protocols
(
    protocol_key varchar(20) not null
        primary key,
    display_name varchar(50),
    created_at   timestamp with time zone default CURRENT_TIMESTAMP
);

alter table service_protocols
    owner to postgres;

create table service_types
(
    type_key     varchar(50) not null
        primary key,
    display_name varchar(100),
    created_at   timestamp with time zone default CURRENT_TIMESTAMP
);

alter table service_types
    owner to postgres;

create table check_statuses
(
    status_key   varchar(50) not null
        primary key,
    display_name varchar(100),
    created_at   timestamp with time zone default CURRENT_TIMESTAMP
);

alter table check_statuses
    owner to postgres;

create table incident_types
(
    incident_key varchar(50) not null
        primary key,
    display_name varchar(100),
    created_at   timestamp with time zone default CURRENT_TIMESTAMP
);

alter table incident_types
    owner to postgres;

create table incident_severities
(
    severity_key varchar(50) not null
        primary key,
    display_name varchar(100),
    created_at   timestamp with time zone default CURRENT_TIMESTAMP
);

alter table incident_severities
    owner to postgres;

create table notification_channels
(
    channel_key  varchar(50) not null
        primary key,
    display_name varchar(100),
    created_at   timestamp with time zone default CURRENT_TIMESTAMP
);

alter table notification_channels
    owner to postgres;

create table notification_statuses
(
    status_key   varchar(50) not null
        primary key,
    display_name varchar(100),
    created_at   timestamp with time zone default CURRENT_TIMESTAMP
);

alter table notification_statuses
    owner to postgres;

create table template_types
(
    template_key varchar(100) not null
        primary key,
    display_name varchar(200),
    created_at   timestamp with time zone default CURRENT_TIMESTAMP
);

alter table template_types
    owner to postgres;

create table report_types
(
    report_key   varchar(50) not null
        primary key,
    display_name varchar(100)
);

alter table report_types
    owner to postgres;

create table report_formats
(
    format_key   varchar(20) not null
        primary key,
    display_name varchar(50)
);

alter table report_formats
    owner to postgres;

create table audit_actions
(
    action_key   varchar(50) not null
        primary key,
    display_name varchar(100)
);

alter table audit_actions
    owner to postgres;

create table alert_types
(
    alert_key    varchar(50) not null
        primary key,
    display_name varchar(100)
);

alter table alert_types
    owner to postgres;

create table form_categories
(
    key          varchar(100) not null
        primary key,
    display_name varchar(200)
);

alter table form_categories
    owner to postgres;

create table form_methods
(
    key          varchar(10) not null
        primary key,
    display_name varchar(20)
);

alter table form_methods
    owner to postgres;

create table users
(
    user_id               bigserial
        primary key,
    email                 varchar(255)                                                 not null
        unique,
    password_hash         varchar(60)                                                  not null,
    password_algo         varchar(32)              default 'bcrypt'::character varying not null,
    full_name             varchar(255)                                                 not null,
    role_key              varchar(50)              default 'VIEWER'::character varying not null
        references user_roles,
    is_active             boolean                  default true                        not null,
    is_email_verified     boolean                  default false                       not null,
    two_factor_enabled    boolean                  default false                       not null,
    created_at            timestamp with time zone default CURRENT_TIMESTAMP           not null,
    updated_at            timestamp with time zone default CURRENT_TIMESTAMP           not null,
    last_login            timestamp with time zone,
    failed_login_attempts integer                  default 0                           not null,
    account_locked_until  timestamp with time zone,
    password_changed_at   timestamp with time zone,
    phone_number          varchar(20)
        unique,
    must_change_password  boolean                  default false,
    constraint chk_bcrypt_len
        check (((password_algo)::text <> 'bcrypt'::text) OR (length((password_hash)::text) = 60))
);

comment on table users is 'System users with role-based access control';

alter table users
    owner to postgres;

create index idx_users_email
    on users (email);

create index idx_users_role_key
    on users (role_key);

create index idx_users_is_active
    on users (is_active);

create table two_factor_questions
(
    question_id   bigserial
        primary key,
    question_text varchar(500)                                       not null
        unique,
    is_active     boolean                  default true              not null,
    display_order integer                                            not null,
    created_at    timestamp with time zone default CURRENT_TIMESTAMP not null
);

alter table two_factor_questions
    owner to postgres;

create index idx_2fa_questions_active
    on two_factor_questions (is_active, display_order);

create table user_two_factor_answers
(
    answer_id   bigserial
        primary key,
    user_id     bigint       not null
        references users
            on delete cascade,
    question_id bigint       not null
        references two_factor_questions
            on delete cascade,
    answer_hash varchar(512) not null,
    created_at  timestamp with time zone default CURRENT_TIMESTAMP,
    updated_at  timestamp with time zone default CURRENT_TIMESTAMP,
    unique (user_id, question_id)
);

alter table user_two_factor_answers
    owner to postgres;

create index idx_user_2fa_answers_user_id
    on user_two_factor_answers (user_id);

create table jwt_tokens
(
    token_id                 bigserial
        primary key,
    user_id                  bigint                                             not null
        references users
            on delete cascade,
    access_jti               varchar(50)                                        not null,
    refresh_token_hash       varchar(128)                                       not null
        unique,
    access_token_expires_at  timestamp with time zone                           not null,
    refresh_token_expires_at timestamp with time zone                           not null,
    is_revoked               boolean                  default false             not null,
    revoked_at               timestamp with time zone,
    ip_address               inet,
    user_agent               text,
    created_at               timestamp with time zone default CURRENT_TIMESTAMP not null
);

alter table jwt_tokens
    owner to postgres;

create index idx_jwt_tokens_user_id
    on jwt_tokens (user_id);

create index idx_jwt_tokens_access_jti
    on jwt_tokens (access_jti);

create index idx_jwt_tokens_is_revoked
    on jwt_tokens (is_revoked);

create table email_verification_tokens
(
    token_id           bigserial
        primary key,
    user_id            bigint                                             not null
        references users
            on delete cascade,
    verification_token varchar(255)                                       not null
        unique,
    is_used            boolean                  default false             not null,
    expires_at         timestamp with time zone                           not null,
    created_at         timestamp with time zone default CURRENT_TIMESTAMP not null
);

alter table email_verification_tokens
    owner to postgres;

create index idx_email_verification_user_id
    on email_verification_tokens (user_id);

create table password_reset_tokens
(
    token_id         bigserial
        primary key,
    user_id          bigint                                             not null
        references users
            on delete cascade,
    reset_token_hash varchar(128)                                       not null
        unique,
    is_used          boolean                  default false             not null,
    expires_at       timestamp with time zone                           not null,
    created_at       timestamp with time zone default CURRENT_TIMESTAMP not null
);

alter table password_reset_tokens
    owner to postgres;

create index idx_password_reset_user_id
    on password_reset_tokens (user_id);

create table contact_groups
(
    group_id    bigserial
        primary key,
    group_name  varchar(255)                                       not null
        unique,
    description text,
    is_active   boolean                  default true              not null,
    created_at  timestamp with time zone default CURRENT_TIMESTAMP not null,
    updated_at  timestamp with time zone default CURRENT_TIMESTAMP not null,
    created_by  bigint
        constraint fk_contact_groups_created_by
            references users
            on delete set null
);

comment on table contact_groups is 'Groups of contacts for notifications';

alter table contact_groups
    owner to postgres;

create index idx_contact_groups_is_active
    on contact_groups (is_active);

create index idx_contact_groups_created_by
    on contact_groups (created_by);

create table contact_group_members
(
    member_id        bigserial
        primary key,
    group_id         bigint                                             not null
        references contact_groups
            on delete cascade,
    member_name      varchar(255)                                       not null,
    email            varchar(255)                                       not null,
    phone_number     varchar(50),
    telegram_handle  varchar(100),
    email_enabled    boolean                  default true              not null,
    sms_enabled      boolean                  default false             not null,
    telegram_enabled boolean                  default false             not null,
    created_at       timestamp with time zone default CURRENT_TIMESTAMP not null
);

comment on table contact_group_members is 'Individual contacts within groups';

alter table contact_group_members
    owner to postgres;

create index idx_contact_members_group_id
    on contact_group_members (group_id);

create index idx_contact_members_email
    on contact_group_members (email);

create unique index idx_contact_members_group_email
    on contact_group_members (group_id, email);

create table services
(
    service_id             bigserial
        primary key,
    service_name           varchar(255)                                                not null,
    url                    varchar(2048)                                               not null
        unique,
    protocol_key           varchar(20)              default 'HTTPS'::character varying not null
        references service_protocols,
    service_type_key       varchar(50)              default 'WEB'::character varying   not null
        references service_types,
    check_interval_minutes integer                  default 5                          not null
        constraint chk_check_interval
            check (check_interval_minutes > 0),
    retry_count            integer                  default 3                          not null
        constraint chk_retry_count
            check (retry_count >= 0),
    retry_delay_seconds    integer                  default 30                         not null,
    timeout_seconds        integer                  default 30                         not null
        constraint chk_timeout
            check (timeout_seconds > 0),
    is_active              boolean                  default true                       not null,
    created_at             timestamp with time zone default CURRENT_TIMESTAMP          not null,
    updated_at             timestamp with time zone default CURRENT_TIMESTAMP          not null,
    check_config           jsonb                    default '{}'::jsonb                not null,
    created_by_user_id     bigint
                                                                                       references users
                                                                                           on delete set null,
    updated_by_user_id     bigint
                                                                                       references users
                                                                                           on delete set null
);

comment on table services is 'Monitored services (websites, APIs, etc.)';

alter table services
    owner to postgres;

create index idx_services_is_active
    on services (is_active);

create index idx_services_created_by_user_id
    on services (created_by_user_id);

create index idx_services_updated_by_user_id
    on services (updated_by_user_id);

create table service_contact_groups
(
    id         bigserial
        primary key,
    service_id bigint not null
        references services
            on delete cascade,
    group_id   bigint not null
        references contact_groups
            on delete cascade,
    unique (service_id, group_id)
);

alter table service_contact_groups
    owner to postgres;

create index idx_svc_contact_groups_service_id
    on service_contact_groups (service_id);

create index idx_svc_contact_groups_group_id
    on service_contact_groups (group_id);

create table probe_nodes
(
    probe_id         bigserial
        primary key,
    name             varchar(255)                                       not null,
    region           varchar(100),
    endpoint         varchar(500),
    is_active        boolean                  default true              not null,
    last_seen        timestamp with time zone,
    created_at       timestamp with time zone default CURRENT_TIMESTAMP not null,
    ip               inet,
    assignment_count integer                  default 0                 not null
);

alter table probe_nodes
    owner to postgres;

create index idx_probe_nodes_active
    on probe_nodes (is_active);

create unique index idx_probe_nodes_name
    on probe_nodes (name);

create index idx_probe_nodes_assignment_count
    on probe_nodes (assignment_count);

create table uptime_checks
(
    check_id              bigint       default nextval('uptime_checks_check_id_seq'::regclass) not null,
    service_id            bigint                                                               not null
        references services
            on delete cascade,
    probe_id              bigint
                                                                                               references probe_nodes
                                                                                                   on delete set null,
    status_key            varchar(50)                                                          not null
        references check_statuses,
    response_time_ms      integer,
    http_status_code      integer,
    error_message         text,
    attempt_number        integer      default 1                                               not null,
    response_size_bytes   integer,
    tls_version           varchar(50),
    checked_from_location varchar(100) default 'PRIMARY'::character varying,
    checked_at            timestamp with time zone                                             not null,
    checked_from_ip       inet,
    primary key (check_id, checked_at)
)
    partition by RANGE (checked_at);

comment on table uptime_checks is 'Historical record of all uptime checks performed';

alter table uptime_checks
    owner to postgres;

create table ssl_checks
(
    ssl_check_id        bigint  default nextval('ssl_checks_ssl_check_id_seq'::regclass) not null,
    service_id          bigint                                                           not null
        references services
            on delete cascade,
    domain              varchar(255)                                                     not null,
    issuer              varchar(255),
    expiry_date         date                                                             not null,
    days_remaining      integer                                                          not null,
    is_valid            boolean default true                                             not null,
    certificate_details text,
    serial_number       varchar(255),
    fingerprint         varchar(255),
    san                 text[],
    raw_certificate     bytea,
    checked_at          timestamp with time zone                                         not null,
    primary key (ssl_check_id, checked_at)
)
    partition by RANGE (checked_at);

comment on table ssl_checks is 'SSL certificate validity checks';

alter table ssl_checks
    owner to postgres;

create table service_state
(
    service_id            bigint                                                   not null
        primary key
        references services
            on delete cascade,
    current_status_key    varchar(50)              default 'UP'::character varying not null
        references check_statuses
        constraint chk_service_state_status_key
            check ((current_status_key)::text = ANY
                   ((ARRAY ['UP'::character varying, 'DOWN'::character varying, 'DEGRADED'::character varying, 'MAINTENANCE'::character varying, 'UNKNOWN'::character varying])::text[])),
    last_checked          timestamp with time zone,
    last_change_at        timestamp with time zone,
    last_downtime_started timestamp with time zone,
    last_http_status      integer,
    updated_at            timestamp with time zone default CURRENT_TIMESTAMP       not null,
    last_response_time_ms numeric,
    consecutive_failures  integer                  default 0
);

alter table service_state
    owner to postgres;

create index idx_service_state_status
    on service_state (current_status_key);

create index idx_service_state_last_checked
    on service_state (last_checked);

create table maintenance_windows
(
    window_id          bigserial
        primary key,
    service_id         bigint
        references services
            on delete cascade,
    name               varchar(255)                                       not null,
    starts_at          timestamp with time zone                           not null,
    ends_at            timestamp with time zone                           not null,
    is_recurring       boolean                  default false             not null,
    recurrence_rule    text,
    created_at         timestamp with time zone default CURRENT_TIMESTAMP not null,
    created_by_user_id bigint
                                                                          references users
                                                                              on delete set null,
    constraint chk_maintenance_time
        check (ends_at > starts_at)
);

alter table maintenance_windows
    owner to postgres;

create index idx_maintenance_service_time
    on maintenance_windows (service_id, starts_at, ends_at);

create table notification_templates
(
    template_id    bigserial
        primary key,
    template_key   varchar(100)                                       not null
        unique
        references template_types,
    subject        varchar(500),
    message_body   text                                               not null,
    variables_info text,
    is_active      boolean                  default true              not null,
    created_at     timestamp with time zone default CURRENT_TIMESTAMP not null,
    updated_at     timestamp with time zone default CURRENT_TIMESTAMP not null
);

comment on table notification_templates is 'Customizable notification message templates';

alter table notification_templates
    owner to postgres;

create index idx_notification_templates_key
    on notification_templates (template_key);

create table alert_cooldowns
(
    cooldown_id              bigserial
        primary key,
    service_id               bigint
        references services
            on delete cascade,
    alert_type_key           varchar(50)                                    not null
        references alert_types,
    member_id                bigint
        references contact_group_members
            on delete cascade,
    notification_channel_key varchar(50) default 'EMAIL'::character varying not null
        references notification_channels,
    last_alert_sent          timestamp with time zone                       not null,
    cooldown_minutes         integer     default 60                         not null,
    cooldown_expires_at      timestamp with time zone                       not null,
    constraint alert_cooldowns_service_id_alert_type_key_member_id_notific_key
        unique (service_id, alert_type_key, member_id, notification_channel_key)
);

comment on table alert_cooldowns is 'Prevents duplicate alerts within cooldown period';

alter table alert_cooldowns
    owner to postgres;

create index idx_alert_cooldowns_service_id
    on alert_cooldowns (service_id);

create table service_uptime_stats
(
    stat_id                bigserial
        primary key,
    service_id             bigint                                             not null
        references services
            on delete cascade,
    stat_date              date                                               not null,
    uptime_percentage      numeric(5, 2)                                      not null,
    total_checks           integer                                            not null,
    successful_checks      integer                                            not null,
    failed_checks          integer                                            not null,
    avg_response_time_ms   integer,
    min_response_time_ms   integer,
    max_response_time_ms   integer,
    total_downtime_seconds integer                  default 0                 not null,
    created_at             timestamp with time zone default CURRENT_TIMESTAMP not null,
    unique (service_id, stat_date)
);

comment on table service_uptime_stats is 'Daily aggregated uptime statistics per service';

alter table service_uptime_stats
    owner to postgres;

create index idx_stats_service_date
    on service_uptime_stats (service_id asc, stat_date desc);

create table reports
(
    report_id            bigserial
        primary key,
    report_type_key      varchar(50)                                                   not null
        references report_types,
    report_date_from     date                                                          not null,
    report_date_to       date                                                          not null,
    file_path            varchar(1000),
    file_format_key      varchar(20)                                                   not null
        references report_formats,
    generated_by_user_id bigint
                                                                                       references users
                                                                                           on delete set null,
    generated_at         timestamp with time zone default CURRENT_TIMESTAMP            not null,
    is_scheduled         boolean                  default false                        not null,
    parameters           jsonb                    default '{}'::jsonb,
    status_key           varchar(50)              default 'PENDING'::character varying not null,
    file_mime_type       varchar(200),
    file_size_bytes      bigint,
    storage_backend      varchar(50)              default 'local'::character varying,
    expires_at           timestamp with time zone
);

comment on table reports is 'Generated uptime reports';

alter table reports
    owner to postgres;

create index idx_reports_generated_at
    on reports (generated_at desc);

create index idx_reports_status_generated_at
    on reports (status_key asc, generated_at desc);

create index idx_reports_type_generated_at
    on reports (report_type_key asc, generated_at desc);

create table system_settings
(
    setting_id         bigserial
        primary key,
    setting_key        varchar(255)                                       not null
        unique,
    setting_value      text                                               not null,
    description        text,
    updated_at         timestamp with time zone default CURRENT_TIMESTAMP not null,
    updated_by_user_id bigint
                                                                          references users
                                                                              on delete set null,
    setting_value_json jsonb
);

comment on table system_settings is 'System-wide configuration settings';

alter table system_settings
    owner to postgres;

create index idx_system_settings_key
    on system_settings (setting_key);

create table audit_logs
(
    log_id      bigserial
        primary key,
    user_id     bigint
                                                                   references users
                                                                       on delete set null,
    action_key  varchar(50)                                        not null
        references audit_actions,
    entity_type varchar(100),
    entity_id   bigint,
    old_value   jsonb,
    new_value   jsonb,
    ip_address  inet,
    created_at  timestamp with time zone default CURRENT_TIMESTAMP not null
);

comment on table audit_logs is 'Audit trail of all user actions';

alter table audit_logs
    owner to postgres;

create index idx_audit_logs_created_at
    on audit_logs (created_at desc);

create table form_schemas
(
    form_schema_id       bigserial
        primary key,
    form_id              varchar(100)                                       not null
        unique,
    form_name            varchar(255)                                       not null,
    form_category_key    varchar(100)                                       not null
        references form_categories,
    description          text,
    meta_data            jsonb                    default '{}'::jsonb       not null,
    fields_definition    jsonb                                              not null,
    layout_definition    jsonb                                              not null,
    submit_endpoint      varchar(500),
    submit_method_key    varchar(10)              default 'POST'::character varying
        references form_methods,
    success_message      varchar(500),
    error_message        varchar(500),
    redirect_url         varchar(500),
    required_role_key    varchar(50)
        references user_roles,
    required_permissions text[],
    is_active            boolean                  default true              not null,
    is_published         boolean                  default false             not null,
    version              integer                  default 1                 not null,
    created_by_user_id   bigint
                                                                            references users
                                                                                on delete set null,
    updated_by_user_id   bigint
                                                                            references users
                                                                                on delete set null,
    created_at           timestamp with time zone default CURRENT_TIMESTAMP not null,
    updated_at           timestamp with time zone default CURRENT_TIMESTAMP not null,
    published_at         timestamp with time zone
);

alter table form_schemas
    owner to postgres;

create index idx_form_schemas_form_id
    on form_schemas (form_id);

create table scheduled_jobs
(
    job_id              bigserial
        primary key,
    job_name            varchar(255)                                       not null
        unique,
    job_type            varchar(100)                                       not null,
    schedule_expression varchar(255),
    is_active           boolean                  default true              not null,
    last_run_at         timestamp with time zone,
    next_run_at         timestamp with time zone,
    created_at          timestamp with time zone default CURRENT_TIMESTAMP not null,
    parameters          jsonb                    default '{}'::jsonb,
    time_zone           varchar(64),
    created_by_user_id  bigint
                                                                           references users
                                                                               on delete set null,
    last_run_status     varchar(50)
);

alter table scheduled_jobs
    owner to postgres;

create index idx_scheduled_jobs_next_run
    on scheduled_jobs (next_run_at);

create table job_queue
(
    queue_id        bigserial
        primary key,
    job_type        varchar(100)                                                  not null,
    payload         jsonb                    default '{}'::jsonb                  not null,
    status          varchar(30)              default 'PENDING'::character varying not null,
    attempts        integer                  default 0                            not null,
    max_attempts    integer                  default 5                            not null,
    last_attempt_at timestamp with time zone,
    created_at      timestamp with time zone default CURRENT_TIMESTAMP            not null,
    started_at      timestamp with time zone,
    completed_at    timestamp with time zone,
    error_message   text
);

alter table job_queue
    owner to postgres;

create index idx_job_queue_pending_time
    on job_queue (status asc, created_at desc)
    where ((status)::text = 'PENDING'::text);

create table incidents
(
    incident_id                bigserial
        primary key,
    service_id                 bigint                                                      not null
        references services
            on delete cascade,
    incident_type_key          varchar(50)                                                 not null
        references incident_types,
    severity_key               varchar(50)              default 'MAJOR'::character varying not null
        references incident_severities,
    started_at                 timestamp with time zone default CURRENT_TIMESTAMP          not null,
    resolved_at                timestamp with time zone,
    duration_seconds           integer,
    root_cause                 text,
    is_resolved                boolean                  default false                      not null,
    detection_check_id         bigint,
    detection_check_checked_at timestamp with time zone,
    recovery_check_id          bigint,
    recovery_check_checked_at  timestamp with time zone,
    acknowledged_by_user_id    bigint
                                                                                           references users
                                                                                               on delete set null,
    acknowledged_at            timestamp with time zone,
    resolved_by_user_id        bigint
                                                                                           references users
                                                                                               on delete set null
);

comment on table incidents is 'Service incidents (downtime, degradation, SSL issues)';

alter table incidents
    owner to postgres;

create index idx_incidents_service_id
    on incidents (service_id);

create index idx_incidents_is_resolved
    on incidents (is_resolved);

create unique index ux_incidents_service_type_open
    on incidents (service_id, incident_type_key)
    where (is_resolved = false);

create table notifications
(
    notification_id          bigint                   default nextval('notifications_notification_id_seq1'::regclass) not null
        primary key,
    service_id               bigint                                                                                   not null
        references services
            on delete cascade,
    incident_id              bigint
                                                                                                                      references incidents
                                                                                                                          on delete set null,
    member_id                bigint
                                                                                                                      references contact_group_members
                                                                                                                          on delete set null,
    template_id              bigint
                                                                                                                      references notification_templates
                                                                                                                          on delete set null,
    notification_channel_key varchar(50)                                                                              not null
        references notification_channels,
    status_key               varchar(50)              default 'PENDING'::character varying                            not null
        references notification_statuses,
    message_content          text                                                                                     not null,
    attempt_count            integer                  default 0                                                       not null,
    last_attempt_at          timestamp with time zone,
    provider_response        text,
    sent_at                  timestamp with time zone,
    error_message            text,
    created_at               timestamp with time zone default CURRENT_TIMESTAMP                                       not null,
    member_snapshot          jsonb
);

comment on table notifications is 'Log of all notifications sent';

alter table notifications
    owner to postgres;

alter sequence notifications_notification_id_seq1 owned by notifications.notification_id;

create index idx_notifications_pending
    on notifications (status_key asc, created_at desc)
    where ((status_key)::text = 'PENDING'::text);

create index idx_notifications_channel_status_created
    on notifications (notification_channel_key asc, status_key asc, created_at desc);

create index idx_notifications_sent_at
    on notifications (sent_at desc);

create index idx_notifications_member_id
    on notifications (member_id);

create index idx_notifications_member_status_created
    on notifications (member_id asc, status_key asc, created_at desc);

create table service_probe_assignments
(
    id                 bigserial
        primary key,
    service_id         bigint                                             not null
        references services
            on delete cascade,
    probe_id           bigint                                             not null
        references probe_nodes
            on delete cascade,
    priority           integer,
    is_active          boolean                  default true              not null,
    created_at         timestamp with time zone default CURRENT_TIMESTAMP not null,
    created_by_user_id bigint
                                                                          references users
                                                                              on delete set null,
    updated_at         timestamp with time zone default CURRENT_TIMESTAMP not null,
    updated_by_user_id bigint
                                                                          references users
                                                                              on delete set null,
    assignment_count   integer,
    unique (service_id, probe_id)
);

comment on table service_probe_assignments is 'Mapping of services to probe nodes with optional priority and activation flag';

alter table service_probe_assignments
    owner to postgres;

create index idx_spa_service_id
    on service_probe_assignments (service_id);

create index idx_spa_probe_id
    on service_probe_assignments (probe_id);

create index idx_spa_is_active
    on service_probe_assignments (is_active);

create table report_recipients
(
    report_recipient_id bigserial
        primary key,
    report_id           bigint not null
        references reports
            on delete cascade,
    group_id            bigint not null
        references contact_groups
            on delete restrict,
    sent_at             timestamp with time zone default CURRENT_TIMESTAMP,
    status              varchar(50)              default 'PENDING'::character varying,
    delivered_at        timestamp with time zone,
    delivery_status     varchar(50)              default 'PENDING'::character varying,
    notification_id     bigint
                               references notifications
                                   on delete set null,
    unique (report_id, group_id)
);

alter table report_recipients
    owner to postgres;

create index idx_report_recipients_group_id
    on report_recipients (group_id);

create index idx_report_recipients_report_id
    on report_recipients (report_id);

create table notifications_archive
(
    notification_id          bigserial
        primary key,
    service_id               bigint                                                        not null,
    incident_id              bigint,
    member_id                bigint,
    template_id              bigint,
    notification_channel_key varchar(50)                                                   not null,
    status_key               varchar(50)              default 'PENDING'::character varying not null,
    message_content          text                                                          not null,
    attempt_count            integer                  default 0                            not null,
    last_attempt_at          timestamp with time zone,
    provider_response        text,
    sent_at                  timestamp with time zone,
    error_message            text,
    created_at               timestamp with time zone default CURRENT_TIMESTAMP            not null,
    member_snapshot          jsonb,
    archived_at              timestamp with time zone default now()
);

alter table notifications_archive
    owner to postgres;

create index idx_notifications_archive_status_created
    on notifications_archive (status_key asc, created_at desc)
    where ((status_key)::text = 'PENDING'::text);

create index idx_notifications_archive_channel_status_created
    on notifications_archive (notification_channel_key asc, status_key asc, created_at desc);

create index idx_notifications_archive_sent_at
    on notifications_archive (sent_at desc);

create index idx_notifications_archive_member_id
    on notifications_archive (member_id);

create index idx_notifications_archive_member_status_created
    on notifications_archive (member_id asc, status_key asc, created_at desc);

create table uptime_checks_2025_11
    partition of uptime_checks
(
    constraint uptime_checks_probe_id_fkey
    foreign key (probe_id) references probe_nodes
    on delete set null,
    constraint uptime_checks_service_id_fkey
    foreign key (service_id) references services
    on delete cascade,
    constraint uptime_checks_status_key_fkey
    foreign key (status_key) references check_statuses
    )
    FOR VALUES FROM ('2025-11-01 00:00:00+00') TO ('2025-12-01 00:00:00+00');

alter table uptime_checks_2025_11
    owner to postgres;

create index uptime_checks_2025_11_svc_dt
    on uptime_checks_2025_11 (service_id asc, checked_at desc);

create index uptime_checks_2025_11_status_dt
    on uptime_checks_2025_11 (status_key asc, checked_at desc);

create table ssl_checks_2025_11
    partition of ssl_checks
(
    constraint ssl_checks_service_id_fkey
    foreign key (service_id) references services
    on delete cascade
    )
    FOR VALUES FROM ('2025-11-01 00:00:00+00') TO ('2025-12-01 00:00:00+00');

alter table ssl_checks_2025_11
    owner to postgres;

create index ssl_checks_2025_11_svc_dt
    on ssl_checks_2025_11 (service_id asc, checked_at desc);

create index ssl_checks_2025_11_expiry
    on ssl_checks_2025_11 (expiry_date);

create table uptime_checks_2025_12
    partition of uptime_checks
(
    constraint uptime_checks_probe_id_fkey
    foreign key (probe_id) references probe_nodes
    on delete set null,
    constraint uptime_checks_service_id_fkey
    foreign key (service_id) references services
    on delete cascade,
    constraint uptime_checks_status_key_fkey
    foreign key (status_key) references check_statuses
    )
    FOR VALUES FROM ('2025-12-01 00:00:00+00') TO ('2026-01-01 00:00:00+00');

alter table uptime_checks_2025_12
    owner to postgres;

create index uptime_checks_2025_12_svc_dt
    on uptime_checks_2025_12 (service_id asc, checked_at desc);

create index uptime_checks_2025_12_status_dt
    on uptime_checks_2025_12 (status_key asc, checked_at desc);

create table ssl_checks_2025_12
    partition of ssl_checks
(
    constraint ssl_checks_service_id_fkey
    foreign key (service_id) references services
    on delete cascade
    )
    FOR VALUES FROM ('2025-12-01 00:00:00+00') TO ('2026-01-01 00:00:00+00');

alter table ssl_checks_2025_12
    owner to postgres;

create index ssl_checks_2025_12_svc_dt
    on ssl_checks_2025_12 (service_id asc, checked_at desc);

create index ssl_checks_2025_12_expiry
    on ssl_checks_2025_12 (expiry_date);

create materialized view cagg_uptime_hourly as
SELECT service_id,
       date_bin('01:00:00'::interval, checked_at,
                '2000-01-01 00:00:00'::timestamp without time zone::timestamp with time zone) AS hour_bucket,
       count(*)                                                                               AS total_checks,
       count(*) FILTER (WHERE status_key::text = 'UP'::text)                                  AS successful_checks,
    count(*) FILTER (WHERE status_key::text <> 'UP'::text)                                 AS failed_checks,
    avg(response_time_ms)                                                                  AS avg_response_time_ms,
       min(response_time_ms)                                                                  AS min_response_time_ms,
       max(response_time_ms)                                                                  AS max_response_time_ms,
       round(100.0 * count(*) FILTER (WHERE status_key::text = 'UP'::text)::numeric / NULLIF(count(*), 0)::numeric,
             2)                                                                               AS uptime_percentage
FROM uptime_checks
GROUP BY service_id,
         (date_bin('01:00:00'::interval, checked_at,
                   '2000-01-01 00:00:00'::timestamp without time zone::timestamp with time zone));

alter materialized view cagg_uptime_hourly owner to postgres;

create index idx_cagg_uptime_hourly_svc_time
    on cagg_uptime_hourly (service_id asc, hour_bucket desc);

create unique index idx_cagg_uptime_hourly_unique
    on cagg_uptime_hourly (service_id, hour_bucket);

create materialized view cagg_uptime_daily as
SELECT service_id,
    date(checked_at)                                       AS stat_date,
    count(*)                                               AS total_checks,
    count(*) FILTER (WHERE status_key::text = 'UP'::text)  AS up_checks,
    count(*) FILTER (WHERE status_key::text <> 'UP'::text) AS down_checks,
    avg(response_time_ms)                                  AS avg_response_time_ms,
    min(response_time_ms)                                  AS min_response_time_ms,
    max(response_time_ms)                                  AS max_response_time_ms,
    round(100.0 * count(*) FILTER (WHERE status_key::text = 'UP'::text)::numeric / NULLIF(count(*), 0)::numeric,
    2)                                               AS uptime_percentage
FROM uptime_checks
GROUP BY service_id, (date(checked_at));

alter materialized view cagg_uptime_daily owner to postgres;

create index idx_cagg_uptime_daily_svc_date
    on cagg_uptime_daily (service_id asc, stat_date desc);

create unique index idx_cagg_uptime_daily_unique
    on cagg_uptime_daily (service_id, stat_date);

create view vw_ssl_expiring_soon
            (service_id, service_name, url, domain, issuer, expiry_date, days_remaining, is_valid, checked_at) as
SELECT s.service_id,
       s.service_name,
       s.url,
       sc.domain,
       sc.issuer,
       sc.expiry_date,
       sc.days_remaining,
       sc.is_valid,
       sc.checked_at
FROM ssl_checks sc
         JOIN services s ON s.service_id = sc.service_id
WHERE sc.days_remaining <= 30
  AND sc.is_valid = true
  AND sc.checked_at = ((SELECT max(ssl_checks.checked_at) AS max
    FROM ssl_checks
    WHERE ssl_checks.service_id = sc.service_id))
    ORDER BY sc.days_remaining;

alter table vw_ssl_expiring_soon
    owner to postgres;

create function update_updated_at() returns trigger
    language plpgsql
as
$$
BEGIN
    NEW.updated_at = NOW();
RETURN NEW;
END;
$$;

alter function update_updated_at() owner to postgres;

create function update_service_state_on_check() returns trigger
    language plpgsql
as
$$
DECLARE
current_status VARCHAR(50);
BEGIN
    -- Get the current status of the service
SELECT current_status_key INTO current_status FROM public.service_state WHERE service_id = NEW.service_id;

-- If the new check status is different from the current status, update the service_state
IF current_status IS DISTINCT FROM NEW.status_key THEN
UPDATE public.service_state
SET
    current_status_key = NEW.status_key,
    last_checked = NEW.checked_at,
    last_change_at = NOW(),
    last_http_status = NEW.http_status_code,
    last_response_time_ms = NEW.response_time_ms,
    consecutive_failures = CASE
                               WHEN NEW.status_key = 'UP' THEN 0
                               ELSE COALESCE((SELECT consecutive_failures FROM public.service_state WHERE service_id = NEW.service_id), 0) + 1
        END
WHERE service_id = NEW.service_id;
END IF;

RETURN NEW;
END;
$$;

alter function update_service_state_on_check() owner to postgres;

create function create_uptime_checks_partition() returns trigger
    language plpgsql
as
$$
DECLARE
partition_name TEXT;
    start_date TIMESTAMPTZ;
    end_date TIMESTAMPTZ;
BEGIN
    -- Calculate the start and end of the next month
    start_date := date_trunc('month', NEW.checked_at) + INTERVAL '1 month';
    end_date := start_date + INTERVAL '1 month';

    -- Generate the partition name
    partition_name := 'uptime_checks_' || to_char(start_date, 'YYYY_MM');

    -- Check if the partition already exists
    IF NOT EXISTS (
        SELECT 1 FROM pg_tables
        WHERE tablename = partition_name
    ) THEN
        -- Create the new partition
        EXECUTE format(
            'CREATE TABLE public.%I (
                LIKE public.uptime_checks INCLUDING INDEXES,
                constraint uptime_checks_probe_id_fkey
                    foreign key (probe_id) references public.probe_nodes on delete set null,
                constraint uptime_checks_service_id_fkey
                    foreign key (service_id) references public.services on delete cascade,
                constraint uptime_checks_status_key_fkey
                    foreign key (status_key) references public.check_statuses
            ) PARTITION OF public.uptime_checks FOR VALUES FROM (%L) TO (%L)',
            partition_name,
            start_date,
            end_date
        );

        -- Create indexes for the new partition
EXECUTE format(
        'CREATE INDEX %I_svc_dt ON public.%I (service_id ASC, checked_at DESC)',
        partition_name, partition_name
        );

EXECUTE format(
        'CREATE INDEX %I_status_dt ON public.%I (status_key ASC, checked_at DESC)',
        partition_name, partition_name
        );
END IF;

RETURN NEW;
END;
$$;

alter function create_uptime_checks_partition() owner to postgres;

create function create_ssl_checks_partition() returns trigger
    language plpgsql
as
$$
DECLARE
partition_name TEXT;
    start_date TIMESTAMPTZ;
    end_date TIMESTAMPTZ;
BEGIN
    -- Calculate the start and end of the next month
    start_date := date_trunc('month', NEW.checked_at) + INTERVAL '1 month';
    end_date := start_date + INTERVAL '1 month';

    -- Generate the partition name
    partition_name := 'ssl_checks_' || to_char(start_date, 'YYYY_MM');

    -- Check if the partition already exists
    IF NOT EXISTS (
        SELECT 1 FROM pg_tables
        WHERE tablename = partition_name
    ) THEN
        -- Create the new partition
        EXECUTE format(
            'CREATE TABLE public.%I (
                LIKE public.ssl_checks INCLUDING INDEXES,
                constraint ssl_checks_service_id_fkey
                    foreign key (service_id) references public.services on delete cascade
            ) PARTITION OF public.ssl_checks FOR VALUES FROM (%L) TO (%L)',
            partition_name,
            start_date,
            end_date
        );

        -- Create indexes for the new partition
EXECUTE format(
        'CREATE INDEX %I_svc_dt ON public.%I (service_id ASC, checked_at DESC)',
        partition_name, partition_name
        );

EXECUTE format(
        'CREATE INDEX %I_expiry ON public.%I (expiry_date)',
        partition_name, partition_name
        );
END IF;

RETURN NEW;
END;
$$;

alter function create_ssl_checks_partition() owner to postgres;

create function archive_notification() returns trigger
    language plpgsql
as
$$
BEGIN
    -- Insert the notification into the archive table
INSERT INTO public.notifications_archive (
    notification_id, service_id, incident_id, member_id, template_id,
    notification_channel_key, status_key, message_content, attempt_count,
    last_attempt_at, provider_response, sent_at, error_message, created_at, member_snapshot
)
VALUES (
           OLD.notification_id, OLD.service_id, OLD.incident_id, OLD.member_id, OLD.template_id,
           OLD.notification_channel_key, OLD.status_key, OLD.message_content, OLD.attempt_count,
           OLD.last_attempt_at, OLD.provider_response, OLD.sent_at, OLD.error_message, OLD.created_at, OLD.member_snapshot
       );

RETURN OLD;
END;
$$;

alter function archive_notification() owner to postgres;

create function create_uptime_checks_month_partition(p_year integer, p_month integer) returns text
    language plpgsql
as
$$
DECLARE
partition_name TEXT;
    start_date     TIMESTAMPTZ;
    end_date       TIMESTAMPTZ;
BEGIN
    start_date := make_timestamptz(p_year, p_month, 1, 0, 0, 0, 'UTC');
    end_date := start_date + INTERVAL '1 month';
    partition_name := 'uptime_checks_' || to_char(start_date, 'YYYY_MM');

    IF NOT EXISTS (SELECT 1
                   FROM pg_tables
                   WHERE tablename = partition_name) THEN
        EXECUTE format(
                'CREATE TABLE public.%I PARTITION OF public.uptime_checks
                 FOR VALUES FROM (%L) TO (%L)',
                partition_name, start_date, end_date
                );

EXECUTE format(
        'CREATE INDEX %I_svc_dt ON public.%I (service_id ASC, checked_at DESC)',
        partition_name, partition_name
        );

EXECUTE format(
        'CREATE INDEX %I_status_dt ON public.%I (status_key ASC, checked_at DESC)',
        partition_name, partition_name
        );
END IF;

RETURN partition_name;
END;
$$;

alter function create_uptime_checks_month_partition(integer, integer) owner to postgres;

create function create_ssl_checks_month_partition(p_year integer, p_month integer) returns text
    language plpgsql
as
$$
DECLARE
partition_name TEXT;
    start_date     TIMESTAMPTZ;
    end_date       TIMESTAMPTZ;
BEGIN
    start_date := make_timestamptz(p_year, p_month, 1, 0, 0, 0, 'UTC');
    end_date := start_date + INTERVAL '1 month';
    partition_name := 'ssl_checks_' || to_char(start_date, 'YYYY_MM');

    IF NOT EXISTS (SELECT 1
                   FROM pg_tables
                   WHERE tablename = partition_name) THEN
        EXECUTE format(
                'CREATE TABLE public.%I PARTITION OF public.ssl_checks
                 FOR VALUES FROM (%L) TO (%L)',
                partition_name, start_date, end_date
                );

EXECUTE format(
        'CREATE INDEX %I_svc_dt ON public.%I (service_id ASC, checked_at DESC)',
        partition_name, partition_name
        );

EXECUTE format(
        'CREATE INDEX %I_expiry ON public.%I (expiry_date)',
        partition_name, partition_name
        );
END IF;

RETURN partition_name;
END;
$$;

alter function create_ssl_checks_month_partition(integer, integer) owner to postgres;

create function refresh_materialized_views_safely() returns void
    language plpgsql
as
$$
BEGIN
    -- Try concurrent refresh, fall back to non-concurrent if needed
BEGIN
        REFRESH MATERIALIZED VIEW CONCURRENTLY cagg_uptime_hourly;
EXCEPTION WHEN SQLSTATE '55000' THEN -- CONCURRENTLY not allowed
        REFRESH MATERIALIZED VIEW cagg_uptime_hourly;
END;

BEGIN
        REFRESH MATERIALIZED VIEW CONCURRENTLY cagg_uptime_daily;
EXCEPTION WHEN SQLSTATE '55000' THEN -- CONCURRENTLY not allowed
        REFRESH MATERIALIZED VIEW cagg_uptime_daily;
END;
END;
$$;

alter function refresh_materialized_views_safely() owner to postgres;

