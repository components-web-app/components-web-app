<?php

// This file is auto-generated and is for apps only. Bundles SHOULD NOT rely on its content.

namespace Symfony\Component\DependencyInjection\Loader\Configurator;

use Symfony\Component\Config\Loader\ParamConfigurator as Param;

/**
 * This class provides array-shapes for configuring the services and bundles of an application.
 *
 * Services declared with the config() method below are autowired and autoconfigured by default.
 *
 * This is for apps only. Bundles SHOULD NOT use it.
 *
 * Example:
 *
 *     ```php
 *     // config/services.php
 *     namespace Symfony\Component\DependencyInjection\Loader\Configurator;
 *
 *     return App::config([
 *         'services' => [
 *             'App\\' => [
 *                 'resource' => '../src/',
 *             ],
 *         ],
 *     ]);
 *     ```
 *
 * @psalm-type ImportsConfig = list<string|array{
 *     resource: string,
 *     type?: string|null,
 *     ignore_errors?: bool|'not_found',
 * }>
 * @psalm-type ParametersConfig = array<string, scalar|\UnitEnum|array<scalar|\UnitEnum|array<mixed>|Param|null>|Param|null>
 * @psalm-type ArgumentsType = list<mixed>|array<string, mixed>
 * @psalm-type CallType = array<string, ArgumentsType>|array{0:string, 1?:ArgumentsType, 2?:bool}|array{method:string, arguments?:ArgumentsType, returns_clone?:bool}
 * @psalm-type TagsType = list<string|array<string, array<string, mixed>>> // arrays inside the list must have only one element, with the tag name as the key
 * @psalm-type CallbackType = string|array{0:string|ReferenceConfigurator,1:string}|\Closure|ReferenceConfigurator|ExpressionConfigurator
 * @psalm-type DeprecationType = array{package: string, version: string, message?: string}
 * @psalm-type DefaultsType = array{
 *     public?: bool,
 *     tags?: TagsType,
 *     resource_tags?: TagsType,
 *     autowire?: bool,
 *     autoconfigure?: bool,
 *     bind?: array<string, mixed>,
 * }
 * @psalm-type InstanceofType = array{
 *     shared?: bool,
 *     lazy?: bool|string,
 *     public?: bool,
 *     properties?: array<string, mixed>,
 *     configurator?: CallbackType,
 *     calls?: list<CallType>,
 *     tags?: TagsType,
 *     resource_tags?: TagsType,
 *     autowire?: bool,
 *     bind?: array<string, mixed>,
 *     constructor?: string,
 * }
 * @psalm-type DefinitionType = array{
 *     class?: string,
 *     file?: string,
 *     parent?: string,
 *     shared?: bool,
 *     synthetic?: bool,
 *     lazy?: bool|string,
 *     public?: bool,
 *     abstract?: bool,
 *     deprecated?: DeprecationType,
 *     factory?: CallbackType,
 *     configurator?: CallbackType,
 *     arguments?: ArgumentsType,
 *     properties?: array<string, mixed>,
 *     calls?: list<CallType>,
 *     tags?: TagsType,
 *     resource_tags?: TagsType,
 *     decorates?: string,
 *     decorates_tag?: string,
 *     decoration_inner_name?: string,
 *     decoration_priority?: int,
 *     decoration_on_invalid?: 'exception'|'ignore'|null,
 *     autowire?: bool,
 *     autoconfigure?: bool,
 *     bind?: array<string, mixed>,
 *     constructor?: string,
 *     from_callable?: CallbackType,
 * }
 * @psalm-type AliasType = string|array{
 *     alias: string,
 *     public?: bool,
 *     deprecated?: DeprecationType,
 * }
 * @psalm-type PrototypeType = array{
 *     resource: string,
 *     namespace?: string,
 *     exclude?: string|list<string>,
 *     parent?: string,
 *     shared?: bool,
 *     lazy?: bool|string,
 *     public?: bool,
 *     abstract?: bool,
 *     deprecated?: DeprecationType,
 *     factory?: CallbackType,
 *     arguments?: ArgumentsType,
 *     properties?: array<string, mixed>,
 *     configurator?: CallbackType,
 *     calls?: list<CallType>,
 *     tags?: TagsType,
 *     resource_tags?: TagsType,
 *     autowire?: bool,
 *     autoconfigure?: bool,
 *     bind?: array<string, mixed>,
 *     constructor?: string,
 * }
 * @psalm-type StackType = array{
 *     stack: list<DefinitionType|AliasType|PrototypeType|array<class-string, ArgumentsType|null>>,
 *     public?: bool,
 *     deprecated?: DeprecationType,
 *     decorates?: string,
 *     decorates_tag?: string,
 *     decoration_inner_name?: string,
 *     decoration_priority?: int,
 *     decoration_on_invalid?: 'exception'|'ignore'|null,
 * }
 * @psalm-type ServicesConfig = array{
 *     _defaults?: DefaultsType,
 *     _instanceof?: array<class-string, InstanceofType>,
 *     ...<string, DefinitionType|AliasType|PrototypeType|StackType|ArgumentsType|null>
 * }
 * @psalm-type ExtensionType = array<string, mixed>
 * @psalm-type FrameworkConfig = array{
 *     secret?: scalar|Param|null,
 *     http_method_override?: bool|Param, // Set true to enable support for the '_method' request parameter to determine the intended HTTP method on POST requests. // Default: false
 *     allowed_http_method_override?: null|list<string|Param>,
 *     trust_x_sendfile_type_header?: scalar|Param|null, // Set true to enable support for xsendfile in binary file responses. // Default: "%env(bool:default::SYMFONY_TRUST_X_SENDFILE_TYPE_HEADER)%"
 *     ide?: scalar|Param|null, // Default: "%env(default::SYMFONY_IDE)%"
 *     test?: bool|Param,
 *     default_locale?: scalar|Param|null, // Default: "en"
 *     set_locale_from_accept_language?: bool|Param, // Whether to use the Accept-Language HTTP header to set the Request locale (only when the "_locale" request attribute is not passed). // Default: false
 *     set_content_language_from_locale?: bool|Param, // Whether to set the Content-Language HTTP header on the Response using the Request locale. // Default: false
 *     enabled_locales?: list<scalar|Param|null>,
 *     trusted_hosts?: Param|string|list<scalar|Param|null>,
 *     trusted_proxies?: mixed, // Default: ["%env(default::SYMFONY_TRUSTED_PROXIES)%"]
 *     trusted_headers?: Param|string|list<scalar|Param|null>,
 *     error_controller?: scalar|Param|null, // Default: "error_controller"
 *     handle_all_throwables?: bool|Param, // HttpKernel will handle all kinds of \Throwable. // Default: true
 *     csrf_protection?: bool|array{
 *         enabled?: scalar|Param|null, // Default: null
 *         stateless_token_ids?: list<scalar|Param|null>,
 *         check_header?: scalar|Param|null, // Whether to check the CSRF token in a header in addition to a cookie when using stateless protection. // Default: false
 *         cookie_name?: scalar|Param|null, // The name of the cookie to use when using stateless protection. // Default: "csrf-token"
 *     },
 *     form?: bool|array{ // Form configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         csrf_protection?: bool|array{
 *             enabled?: scalar|Param|null, // Default: null
 *             token_id?: scalar|Param|null, // Default: null
 *             field_name?: scalar|Param|null, // Default: "_token"
 *             field_attr?: array<scalar|Param|null>,
 *         },
 *     },
 *     http_cache?: bool|array{ // HTTP cache configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         debug?: bool|Param, // Default: "%kernel.debug%"
 *         trace_level?: "none"|"short"|"full"|Param,
 *         trace_header?: scalar|Param|null,
 *         default_ttl?: int|Param,
 *         private_headers?: list<scalar|Param|null>,
 *         skip_response_headers?: list<scalar|Param|null>,
 *         allow_reload?: bool|Param,
 *         allow_revalidate?: bool|Param,
 *         stale_while_revalidate?: int|Param,
 *         stale_if_error?: int|Param,
 *         terminate_on_cache_hit?: bool|Param, // Deprecated: Setting the "framework.http_cache.terminate_on_cache_hit.terminate_on_cache_hit" configuration option is deprecated. It will be removed in version 9.0.
 *     },
 *     esi?: bool|array{ // ESI configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *     },
 *     ssi?: bool|array{ // SSI configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *     },
 *     fragments?: bool|array{ // Fragments configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         hinclude_default_template?: scalar|Param|null, // Default: null
 *         path?: scalar|Param|null, // Default: "/_fragment"
 *     },
 *     profiler?: bool|array{ // Profiler configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         collect?: bool|Param, // Default: true
 *         collect_parameter?: scalar|Param|null, // The name of the parameter to use to enable or disable collection on a per request basis. // Default: null
 *         only_exceptions?: bool|Param, // Default: false
 *         only_main_requests?: bool|Param, // Default: false
 *         dsn?: scalar|Param|null, // Default: "file:%kernel.cache_dir%/profiler"
 *         collect_serializer_data?: true|Param, // Deprecated: Setting the "framework.profiler.collect_serializer_data.collect_serializer_data" configuration option is deprecated. It will be removed in version 9.0. // Default: true
 *     },
 *     workflows?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         workflows?: array<array{ // Default: []
 *             audit_trail?: bool|array{
 *                 enabled?: bool|Param, // Resolved at compile time // Default: false
 *             },
 *             type?: "workflow"|"state_machine"|Param, // Default: "state_machine"
 *             marking_store?: array{
 *                 type?: "method"|Param,
 *                 property?: scalar|Param|null,
 *                 service?: scalar|Param|null,
 *             },
 *             supports?: Param|string|list<scalar|Param|null>,
 *             definition_validators?: list<scalar|Param|null>,
 *             support_strategy?: scalar|Param|null,
 *             initial_marking?: \BackedEnum|Param|string|list<scalar|Param|null>,
 *             events_to_dispatch?: null|list<string|Param>,
 *             places?: Param|string|list<array{ // Default: []
 *                 name?: scalar|Param|null,
 *                 metadata?: array<mixed>,
 *             }>,
 *             transitions?: list<array{ // Default: []
 *                 name?: string|Param,
 *                 guard?: string|Param, // An expression to block the transition.
 *                 from?: \BackedEnum|Param|string|list<array{ // Default: []
 *                     place?: string|Param,
 *                     weight?: int|Param, // Default: 1
 *                 }>,
 *                 to?: \BackedEnum|Param|string|list<array{ // Default: []
 *                     place?: string|Param,
 *                     weight?: int|Param, // Default: 1
 *                 }>,
 *                 weight?: int|Param, // Default: 1
 *                 metadata?: array<mixed>,
 *             }>,
 *             metadata?: array<mixed>,
 *         }>,
 *     },
 *     router?: bool|array{ // Router configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         resource?: scalar|Param|null,
 *         type?: scalar|Param|null,
 *         default_uri?: scalar|Param|null, // The default URI used to generate URLs in a non-HTTP context. // Default: null
 *         http_port?: scalar|Param|null, // Default: 80
 *         https_port?: scalar|Param|null, // Default: 443
 *         strict_requirements?: scalar|Param|null, // set to true to throw an exception when a parameter does not match the requirements set to false to disable exceptions when a parameter does not match the requirements (and return null instead) set to null to disable parameter checks against requirements 'true' is the preferred configuration in development mode, while 'false' or 'null' might be preferred in production // Default: true
 *         utf8?: bool|Param, // Default: true
 *     },
 *     session?: bool|array{ // Session configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         storage_factory_id?: scalar|Param|null, // Default: "session.storage.factory.native"
 *         handler_id?: scalar|Param|null, // Defaults to using the native session handler, or to the native *file* session handler if "save_path" is not null.
 *         name?: scalar|Param|null,
 *         cookie_lifetime?: scalar|Param|null,
 *         cookie_path?: scalar|Param|null,
 *         cookie_domain?: scalar|Param|null,
 *         cookie_secure?: true|false|"auto"|Param, // Default: "auto"
 *         cookie_httponly?: bool|Param, // Default: true
 *         cookie_samesite?: null|"lax"|"strict"|"none"|Param, // Default: "lax"
 *         use_cookies?: bool|Param,
 *         gc_divisor?: scalar|Param|null,
 *         gc_probability?: scalar|Param|null,
 *         gc_maxlifetime?: scalar|Param|null,
 *         save_path?: scalar|Param|null, // Defaults to "%kernel.share_dir%/sessions" if the "handler_id" option is not null.
 *         metadata_update_threshold?: int|Param, // Seconds to wait between 2 session metadata updates. // Default: 0
 *     },
 *     request?: bool|array{ // Request configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         formats?: array<Param|string|list<scalar|Param|null>>,
 *     },
 *     assets?: bool|array{ // Assets configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         strict_mode?: bool|Param, // Throw an exception if an entry is missing from the manifest.json. // Default: false
 *         version_strategy?: scalar|Param|null, // Default: null
 *         version?: scalar|Param|null, // Default: null
 *         version_format?: scalar|Param|null, // Default: "%%s?%%s"
 *         json_manifest_path?: scalar|Param|null, // Default: null
 *         base_path?: scalar|Param|null, // Default: ""
 *         base_urls?: Param|string|list<scalar|Param|null>,
 *         packages?: array<array{ // Default: []
 *             strict_mode?: bool|Param, // Throw an exception if an entry is missing from the manifest.json. // Default: false
 *             version_strategy?: scalar|Param|null, // Default: null
 *             version?: scalar|Param|null,
 *             version_format?: scalar|Param|null, // Default: null
 *             json_manifest_path?: scalar|Param|null, // Default: null
 *             base_path?: scalar|Param|null, // Default: ""
 *             base_urls?: Param|string|list<scalar|Param|null>,
 *         }>,
 *     },
 *     asset_mapper?: bool|array{ // Asset Mapper configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         paths?: Param|string|array<scalar|Param|null>,
 *         excluded_patterns?: list<scalar|Param|null>,
 *         exclude_dotfiles?: bool|Param, // If true, any files starting with "." will be excluded from the asset mapper. // Default: true
 *         server?: bool|Param, // If true, a "dev server" will return the assets from the public directory (true in "debug" mode only by default). // Default: true
 *         public_prefix?: scalar|Param|null, // The public path where the assets will be written to (and served from when "server" is true). // Default: "/assets/"
 *         missing_import_mode?: "strict"|"warn"|"ignore"|Param, // Behavior if an asset cannot be found when imported from JavaScript or CSS files - e.g. "import './non-existent.js'". "strict" means an exception is thrown, "warn" means a warning is logged, "ignore" means the import is left as-is. // Default: "warn"
 *         extensions?: array<scalar|Param|null>,
 *         importmap_path?: scalar|Param|null, // The path of the importmap.php file. // Default: "%kernel.project_dir%/importmap.php"
 *         importmap_polyfill?: scalar|Param|null, // The importmap name that will be used to load the polyfill. Set to false to disable. // Default: "es-module-shims"
 *         importmap_script_attributes?: array<scalar|Param|null>,
 *         vendor_dir?: scalar|Param|null, // The directory to store JavaScript vendors. // Default: "%kernel.project_dir%/assets/vendor"
 *         precompress?: bool|array{ // Precompress assets with Brotli, Zstandard and gzip.
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             formats?: list<scalar|Param|null>,
 *             extensions?: list<scalar|Param|null>,
 *         },
 *     },
 *     translator?: bool|array{ // Translator configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         fallbacks?: Param|string|list<scalar|Param|null>,
 *         logging?: bool|Param, // Default: false
 *         formatter?: scalar|Param|null, // Default: "translator.formatter.default"
 *         cache_dir?: scalar|Param|null, // Default: "%kernel.cache_dir%/translations"
 *         default_path?: scalar|Param|null, // The default path used to load translations. // Default: "%kernel.project_dir%/translations"
 *         paths?: list<scalar|Param|null>,
 *         pseudo_localization?: bool|array{
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             accents?: bool|Param, // Default: true
 *             expansion_factor?: float|Param, // Default: 1.0
 *             brackets?: bool|Param, // Default: true
 *             parse_html?: bool|Param, // Default: false
 *             localizable_html_attributes?: list<scalar|Param|null>,
 *         },
 *         providers?: array<array{ // Default: []
 *             dsn?: scalar|Param|null,
 *             domains?: list<scalar|Param|null>,
 *             locales?: list<scalar|Param|null>,
 *         }>,
 *         globals?: array<Param|string|array{ // Default: []
 *             value?: mixed,
 *             message?: string|Param,
 *             parameters?: array<scalar|Param|null>,
 *             domain?: string|Param,
 *         }>,
 *     },
 *     validation?: bool|array{ // Validation configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         enable_attributes?: bool|Param, // Default: true
 *         static_method?: Param|string|list<scalar|Param|null>,
 *         translation_domain?: scalar|Param|null, // Default: "validators"
 *         email_validation_mode?: "html5"|"html5-allow-no-tld"|"strict"|Param, // Default: "html5"
 *         mapping?: array{
 *             paths?: list<scalar|Param|null>,
 *         },
 *         not_compromised_password?: bool|array{
 *             enabled?: bool|Param, // When disabled, compromised passwords will be accepted as valid. // Resolved at compile time // Default: true
 *             endpoint?: scalar|Param|null, // API endpoint for the NotCompromisedPassword Validator. // Default: null
 *         },
 *         disable_translation?: bool|Param, // Default: false
 *         property_metadata_existence_check?: bool|Param, // When enabled, validateProperty() and validatePropertyValue() throw an exception if no metadata is found for the given property. // Default: false
 *         auto_mapping?: array<array{ // Default: []
 *             services?: list<scalar|Param|null>,
 *         }>,
 *     },
 *     serializer?: bool|array{ // Serializer configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         enable_attributes?: bool|Param, // Default: true
 *         name_converter?: scalar|Param|null,
 *         circular_reference_handler?: scalar|Param|null,
 *         max_depth_handler?: scalar|Param|null,
 *         mapping?: array{
 *             paths?: list<scalar|Param|null>,
 *         },
 *         default_context?: array<mixed>,
 *         named_serializers?: array<array{ // Default: []
 *             name_converter?: scalar|Param|null,
 *             default_context?: array<mixed>,
 *             include_built_in_normalizers?: bool|Param, // Whether to include the built-in normalizers // Default: true
 *             include_built_in_encoders?: bool|Param, // Whether to include the built-in encoders // Default: true
 *         }>,
 *     },
 *     property_access?: bool|array{ // Property access configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         magic_call?: bool|Param, // Default: false
 *         magic_get?: bool|Param, // Default: true
 *         magic_set?: bool|Param, // Default: true
 *         throw_exception_on_invalid_index?: bool|Param, // Default: false
 *         throw_exception_on_invalid_property_path?: bool|Param, // Default: true
 *     },
 *     type_info?: bool|array{ // Type info configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         aliases?: array<scalar|Param|null>,
 *     },
 *     property_info?: bool|array{ // Property info configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         with_constructor_extractor?: bool|Param, // Registers the constructor extractor. // Default: true
 *     },
 *     cache?: array{ // Cache configuration
 *         prefix_seed?: scalar|Param|null, // Used to namespace cache keys when using several apps with the same shared backend. // Default: "_%kernel.project_dir%.%kernel.container_class%"
 *         app?: scalar|Param|null, // App related cache pools configuration. // Default: "cache.adapter.filesystem"
 *         system?: scalar|Param|null, // System related cache pools configuration. // Default: "cache.adapter.system"
 *         directory?: scalar|Param|null, // Default: "%kernel.share_dir%/pools/app"
 *         default_psr6_provider?: scalar|Param|null,
 *         default_redis_provider?: scalar|Param|null, // Default: "redis://localhost"
 *         default_valkey_provider?: scalar|Param|null, // Default: "valkey://localhost"
 *         default_memcached_provider?: scalar|Param|null, // Default: "memcached://localhost"
 *         default_doctrine_dbal_provider?: scalar|Param|null, // Default: "database_connection"
 *         default_pdo_provider?: scalar|Param|null, // Default: null
 *         pools?: array<array{ // Default: []
 *             adapters?: Param|string|list<scalar|Param|null>,
 *             tags?: scalar|Param|null, // Default: null
 *             public?: bool|Param, // Default: false
 *             default_lifetime?: scalar|Param|null, // Default lifetime of the pool.
 *             provider?: scalar|Param|null, // Overwrite the setting from the default provider for this adapter.
 *             early_expiration_message_bus?: scalar|Param|null,
 *             clearer?: scalar|Param|null,
 *             marshaller?: scalar|Param|null, // The marshaller service to use for this pool.
 *         }>,
 *     },
 *     php_errors?: array{ // PHP errors handling configuration
 *         log?: mixed, // Use the application logger instead of the PHP logger for logging PHP errors. // Default: true
 *         throw?: bool|Param, // Throw PHP errors as \ErrorException instances. // Default: true
 *     },
 *     exceptions?: array<array{ // Default: []
 *         log_level?: scalar|Param|null, // The level of log message. Null to let Symfony decide. // Default: null
 *         status_code?: scalar|Param|null, // The status code of the response. Null or 0 to let Symfony decide. // Default: null
 *         log_channel?: scalar|Param|null, // The channel of log message. Null to let Symfony decide. // Default: null
 *     }>,
 *     web_link?: bool|array{ // Web links configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *     },
 *     lock?: Param|bool|string|array{ // Lock configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         resources?: Param|string|array<Param|string|list<scalar|Param|null>>,
 *     },
 *     semaphore?: Param|bool|string|array{ // Semaphore configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         resources?: Param|string|array<scalar|Param|null>,
 *     },
 *     messenger?: bool|array{ // Messenger configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         routing?: array<Param|string|list<scalar|Param|null>>,
 *         serializer?: array{
 *             default_serializer?: scalar|Param|null, // Service id to use as the default serializer for the transports. // Default: "messenger.transport.native_php_serializer"
 *             symfony_serializer?: array{
 *                 format?: scalar|Param|null, // Serialization format for the messenger.transport.symfony_serializer service (which is not the serializer used by default). // Default: "json"
 *                 context?: array<mixed>,
 *             },
 *         },
 *         transports?: array<Param|string|array{ // Default: []
 *             dsn?: scalar|Param|null,
 *             serializer?: scalar|Param|null, // Service id of a custom serializer to use. // Default: null
 *             options?: array<mixed>,
 *             failure_transport?: scalar|Param|null, // Transport name to send failed messages to (after all retries have failed). // Default: null
 *             retry_strategy?: Param|string|array{
 *                 service?: scalar|Param|null, // Service id to override the retry strategy entirely. // Default: null
 *                 max_retries?: int|Param, // Default: 3
 *                 delay?: int|Param, // Time in ms to delay (or the initial value when multiplier is used). // Default: 1000
 *                 multiplier?: float|Param, // If greater than 1, delay will grow exponentially for each retry: this delay = (delay * (multiple ^ retries)). // Default: 2
 *                 max_delay?: int|Param, // Max time in ms that a retry should ever be delayed (0 = infinite). // Default: 0
 *                 jitter?: float|Param, // Randomness to apply to the delay (between 0 and 1). // Default: 0.1
 *             },
 *             rate_limiter?: scalar|Param|null, // Rate limiter name to use when processing messages. // Default: null
 *         }>,
 *         failure_transport?: scalar|Param|null, // Transport name to send failed messages to (after all retries have failed). // Default: null
 *         stop_worker_on_signals?: Param|int|string|list<scalar|Param|null>,
 *         default_bus?: scalar|Param|null, // Default: null
 *         buses?: array<array{ // Default: {"messenger.bus.default":{"default_middleware":{"enabled":true,"allow_no_handlers":false,"allow_no_senders":true},"middleware":[]}}
 *             default_middleware?: Param|bool|string|array{
 *                 enabled?: bool|Param, // Resolved at compile time // Default: true
 *                 allow_no_handlers?: bool|Param, // Default: false
 *                 allow_no_senders?: bool|Param, // Default: true
 *             },
 *             middleware?: Param|string|list<Param|string|array{ // Default: []
 *                 id?: scalar|Param|null,
 *                 arguments?: list<mixed>,
 *             }>,
 *         }>,
 *     },
 *     scheduler?: bool|array{ // Scheduler configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *     },
 *     disallow_search_engine_index?: bool|Param, // Enabled by default when debug is enabled. // Default: true
 *     http_client?: bool|array{ // HTTP Client configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         max_host_connections?: int|Param, // The maximum number of connections to a single host.
 *         default_options?: array{
 *             headers?: array<mixed>,
 *             vars?: array<mixed>,
 *             max_redirects?: int|Param, // The maximum number of redirects to follow.
 *             http_version?: scalar|Param|null, // The default HTTP version, typically 1.1 or 2.0, leave to null for the best version.
 *             resolve?: array<scalar|Param|null>,
 *             proxy?: scalar|Param|null, // The URL of the proxy to pass requests through or null for automatic detection.
 *             no_proxy?: scalar|Param|null, // A comma separated list of hosts that do not require a proxy to be reached.
 *             timeout?: float|Param, // The idle timeout, defaults to the "default_socket_timeout" ini parameter.
 *             max_duration?: float|Param, // The maximum execution time for the request+response as a whole.
 *             bindto?: scalar|Param|null, // A network interface name, IP address, a host name or a UNIX socket to bind to.
 *             verify_peer?: bool|Param, // Indicates if the peer should be verified in a TLS context.
 *             verify_host?: bool|Param, // Indicates if the host should exist as a certificate common name.
 *             cafile?: scalar|Param|null, // A certificate authority file.
 *             capath?: scalar|Param|null, // A directory that contains multiple certificate authority files.
 *             local_cert?: scalar|Param|null, // A PEM formatted certificate file.
 *             local_pk?: scalar|Param|null, // A private key file.
 *             passphrase?: scalar|Param|null, // The passphrase used to encrypt the "local_pk" file.
 *             ciphers?: scalar|Param|null, // A list of TLS ciphers separated by colons, commas or spaces (e.g. "RC3-SHA:TLS13-AES-128-GCM-SHA256"...)
 *             peer_fingerprint?: array{ // Associative array: hashing algorithm => hash(es).
 *                 sha1?: mixed,
 *                 pin-sha256?: mixed,
 *                 md5?: mixed,
 *             },
 *             crypto_method?: scalar|Param|null, // The minimum version of TLS to accept; must be one of STREAM_CRYPTO_METHOD_TLSv*_CLIENT constants.
 *             extra?: array<mixed>,
 *             rate_limiter?: scalar|Param|null, // Rate limiter name to use for throttling requests. // Default: null
 *             caching?: bool|array{ // Caching configuration.
 *                 enabled?: bool|Param, // Resolved at compile time // Default: false
 *                 cache_pool?: string|Param, // The taggable cache pool to use for storing the responses. // Default: "cache.http_client"
 *                 shared?: bool|Param, // Indicates whether the cache is shared (public) or private. // Default: true
 *                 max_ttl?: int|Param, // The maximum TTL (in seconds) allowed for cached responses. // Default: 86400
 *             },
 *             retry_failed?: bool|array{
 *                 enabled?: bool|Param, // Resolved at compile time // Default: false
 *                 retry_strategy?: scalar|Param|null, // service id to override the retry strategy. // Default: null
 *                 http_codes?: Param|int|string|array<array{ // Default: []
 *                     code?: int|Param,
 *                     methods?: Param|string|list<string|Param>,
 *                 }>,
 *                 max_retries?: int|Param, // Default: 3
 *                 delay?: int|Param, // Time in ms to delay (or the initial value when multiplier is used). // Default: 1000
 *                 multiplier?: float|Param, // If greater than 1, delay will grow exponentially for each retry: delay * (multiple ^ retries). // Default: 2
 *                 max_delay?: int|Param, // Max time in ms that a retry should ever be delayed (0 = infinite). // Default: 0
 *                 jitter?: float|Param, // Randomness in percent (between 0 and 1) to apply to the delay. // Default: 0.1
 *             },
 *         },
 *         mock_response_factory?: scalar|Param|null, // `true` to always return empty 200 responses, or the id of the service to use to generate mock responses - which should be either an invokable or an iterable.
 *         scoped_clients?: array<Param|string|array{ // Default: []
 *             scope?: scalar|Param|null, // The regular expression that the request URL must match before adding the other options. When none is provided, the base URI is used instead. The regular expression should end with a "/", for example "https://api\.github\.com/", so that it doesn't match other hosts.
 *             base_uri?: scalar|Param|null, // The URI to resolve relative URLs, following rules in RFC 3985, section 2.
 *             auth_basic?: scalar|Param|null, // An HTTP Basic authentication "username:password".
 *             auth_bearer?: scalar|Param|null, // A token enabling HTTP Bearer authorization.
 *             auth_ntlm?: scalar|Param|null, // A "username:password" pair to use Microsoft NTLM authentication (requires the cURL extension).
 *             query?: array<scalar|Param|null>,
 *             headers?: array<mixed>,
 *             max_redirects?: int|Param, // The maximum number of redirects to follow.
 *             http_version?: scalar|Param|null, // The default HTTP version, typically 1.1 or 2.0, leave to null for the best version.
 *             resolve?: array<scalar|Param|null>,
 *             proxy?: scalar|Param|null, // The URL of the proxy to pass requests through or null for automatic detection.
 *             no_proxy?: scalar|Param|null, // A comma separated list of hosts that do not require a proxy to be reached.
 *             timeout?: float|Param, // The idle timeout, defaults to the "default_socket_timeout" ini parameter.
 *             max_duration?: float|Param, // The maximum execution time for the request+response as a whole.
 *             bindto?: scalar|Param|null, // A network interface name, IP address, a host name or a UNIX socket to bind to.
 *             verify_peer?: bool|Param, // Indicates if the peer should be verified in a TLS context.
 *             verify_host?: bool|Param, // Indicates if the host should exist as a certificate common name.
 *             cafile?: scalar|Param|null, // A certificate authority file.
 *             capath?: scalar|Param|null, // A directory that contains multiple certificate authority files.
 *             local_cert?: scalar|Param|null, // A PEM formatted certificate file.
 *             local_pk?: scalar|Param|null, // A private key file.
 *             passphrase?: scalar|Param|null, // The passphrase used to encrypt the "local_pk" file.
 *             ciphers?: scalar|Param|null, // A list of TLS ciphers separated by colons, commas or spaces (e.g. "RC3-SHA:TLS13-AES-128-GCM-SHA256"...).
 *             peer_fingerprint?: array{ // Associative array: hashing algorithm => hash(es).
 *                 sha1?: mixed,
 *                 pin-sha256?: mixed,
 *                 md5?: mixed,
 *             },
 *             crypto_method?: scalar|Param|null, // The minimum version of TLS to accept; must be one of STREAM_CRYPTO_METHOD_TLSv*_CLIENT constants.
 *             mock_response_factory?: scalar|Param|null, // `true` to always return empty 200 responses, `false` to disable mocking, or the id of the service to use to generate mock responses (invokable or iterable).
 *             extra?: array<mixed>,
 *             rate_limiter?: scalar|Param|null, // Rate limiter name to use for throttling requests. // Default: null
 *             caching?: bool|array{ // Caching configuration.
 *                 enabled?: bool|Param, // Resolved at compile time // Default: false
 *                 cache_pool?: string|Param, // The taggable cache pool to use for storing the responses. // Default: "cache.http_client"
 *                 shared?: bool|Param, // Indicates whether the cache is shared (public) or private. // Default: true
 *                 max_ttl?: int|Param, // The maximum TTL (in seconds) allowed for cached responses. // Default: 86400
 *             },
 *             retry_failed?: bool|array{
 *                 enabled?: bool|Param, // Resolved at compile time // Default: false
 *                 retry_strategy?: scalar|Param|null, // service id to override the retry strategy. // Default: null
 *                 http_codes?: Param|int|string|array<array{ // Default: []
 *                     code?: int|Param,
 *                     methods?: Param|string|list<string|Param>,
 *                 }>,
 *                 max_retries?: int|Param, // Default: 3
 *                 delay?: int|Param, // Time in ms to delay (or the initial value when multiplier is used). // Default: 1000
 *                 multiplier?: float|Param, // If greater than 1, delay will grow exponentially for each retry: delay * (multiple ^ retries). // Default: 2
 *                 max_delay?: int|Param, // Max time in ms that a retry should ever be delayed (0 = infinite). // Default: 0
 *                 jitter?: float|Param, // Randomness in percent (between 0 and 1) to apply to the delay. // Default: 0.1
 *             },
 *         }>,
 *     },
 *     mailer?: bool|array{ // Mailer configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         message_bus?: scalar|Param|null, // The message bus to use. Defaults to the default bus if the Messenger component is installed. // Default: null
 *         dsn?: scalar|Param|null, // Default: null
 *         transports?: array<scalar|Param|null>,
 *         envelope?: array{ // Mailer Envelope configuration
 *             sender?: scalar|Param|null,
 *             recipients?: Param|string|list<scalar|Param|null>,
 *             allowed_recipients?: Param|string|list<scalar|Param|null>,
 *         },
 *         headers?: array<Param|string|array{ // Default: []
 *             value?: mixed,
 *         }>,
 *         dkim_signer?: bool|array{ // DKIM signer configuration
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             key?: scalar|Param|null, // Key content, or path to key (in PEM format with the `file://` prefix) // Default: ""
 *             domain?: scalar|Param|null, // Default: ""
 *             select?: scalar|Param|null, // Default: ""
 *             passphrase?: scalar|Param|null, // The private key passphrase // Default: ""
 *             options?: array<mixed>,
 *         },
 *         smime_signer?: bool|array{ // S/MIME signer configuration
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             key?: scalar|Param|null, // Path to key (in PEM format) // Default: ""
 *             certificate?: scalar|Param|null, // Path to certificate (in PEM format without the `file://` prefix) // Default: ""
 *             passphrase?: scalar|Param|null, // The private key passphrase // Default: null
 *             extra_certificates?: scalar|Param|null, // Default: null
 *             sign_options?: int|Param|null, // Default: null
 *         },
 *         smime_encrypter?: bool|array{ // S/MIME encrypter configuration
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             repository?: scalar|Param|null, // S/MIME certificate repository service. This service shall implement the `Symfony\Component\Mailer\EventListener\SmimeCertificateRepositoryInterface`. // Default: ""
 *             cipher?: int|Param|null, // A set of algorithms used to encrypt the message // Default: null
 *         },
 *     },
 *     secrets?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         vault_directory?: scalar|Param|null, // Default: "%kernel.project_dir%/config/secrets/%kernel.runtime_environment%"
 *         local_dotenv_file?: scalar|Param|null, // Default: "%kernel.project_dir%/.env.%kernel.environment%.local"
 *         decryption_env_var?: scalar|Param|null, // Default: "base64:default::SYMFONY_DECRYPTION_SECRET"
 *     },
 *     notifier?: bool|array{ // Notifier configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         message_bus?: scalar|Param|null, // The message bus to use. Defaults to the default bus if the Messenger component is installed. // Default: null
 *         chatter_transports?: array<scalar|Param|null>,
 *         texter_transports?: array<scalar|Param|null>,
 *         notification_on_failed_messages?: bool|Param, // Default: false
 *         channel_policy?: array<Param|string|list<scalar|Param|null>>,
 *         admin_recipients?: list<array{ // Default: []
 *             email?: scalar|Param|null,
 *             phone?: scalar|Param|null, // Default: ""
 *         }>,
 *     },
 *     rate_limiter?: bool|array{ // Rate limiter configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         limiters?: array<array{ // Default: []
 *             lock_factory?: scalar|Param|null, // The service ID of the lock factory used by this limiter (or null to disable locking). // Default: "auto"
 *             cache_pool?: scalar|Param|null, // The cache pool to use for storing the current limiter state. // Default: "cache.rate_limiter"
 *             storage_service?: scalar|Param|null, // The service ID of a custom storage implementation, this precedes any configured "cache_pool". // Default: null
 *             policy?: "fixed_window"|"token_bucket"|"sliding_window"|"compound"|"no_limit"|Param, // The algorithm to be used by this limiter.
 *             limiters?: Param|string|list<scalar|Param|null>,
 *             limit?: int|Param, // The maximum allowed hits in a fixed interval or burst.
 *             interval?: scalar|Param|null, // Configures the fixed interval if "policy" is set to "fixed_window" or "sliding_window". The value must be a number followed by "second", "minute", "hour", "day", "week" or "month" (or their plural equivalent).
 *             rate?: array{ // Configures the fill rate if "policy" is set to "token_bucket".
 *                 interval?: scalar|Param|null, // Configures the rate interval. The value must be a number followed by "second", "minute", "hour", "day", "week" or "month" (or their plural equivalent).
 *                 amount?: int|Param, // Amount of tokens to add each interval. // Default: 1
 *             },
 *             anchor_at?: scalar|Param|null, // Aligns the "fixed_window" policy to a calendar (e.g. "2024-01-05 00:00:00 UTC" combined with `interval: 1 month` resets the counter on the 5th of each month). UTC if not specified. // Default: null
 *         }>,
 *     },
 *     uid?: bool|array{ // Uid configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         default_uuid_version?: 7|6|4|1|Param, // Default: 7
 *         name_based_uuid_version?: 5|3|Param, // Default: 5
 *         name_based_uuid_namespace?: scalar|Param|null,
 *         time_based_uuid_version?: 7|6|1|Param, // Default: 7
 *         time_based_uuid_node?: scalar|Param|null,
 *         uuid47_secret?: scalar|Param|null, // A high-entropy secret used by the "uuid47_transformer" service. Defaults to "kernel.secret". // Default: null
 *     },
 *     html_sanitizer?: bool|array{ // HtmlSanitizer configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         sanitizers?: array<array{ // Default: []
 *             default_action?: "drop"|"block"|"allow"|Param, // Defines how the sanitizer must behave by default.
 *             allow_safe_elements?: bool|Param, // Allows "safe" elements and attributes. // Default: false
 *             allow_static_elements?: bool|Param, // Allows all static elements and attributes from the W3C Sanitizer API standard. // Default: false
 *             allow_elements?: array<mixed>,
 *             block_elements?: Param|string|list<string|Param>,
 *             drop_elements?: Param|string|list<string|Param>,
 *             allow_attributes?: array<mixed>,
 *             drop_attributes?: array<mixed>,
 *             force_attributes?: array<array<string|Param>>,
 *             force_https_urls?: bool|Param, // Transforms URLs using the HTTP scheme to use the HTTPS scheme instead. // Default: false
 *             allowed_link_schemes?: Param|string|list<string|Param>,
 *             allowed_link_hosts?: Param|null|string|list<string|Param>,
 *             allow_relative_links?: bool|Param, // Allows relative URLs to be used in links href attributes. // Default: false
 *             allowed_media_schemes?: Param|string|list<string|Param>,
 *             allowed_media_hosts?: Param|null|string|list<string|Param>,
 *             allow_relative_medias?: bool|Param, // Allows relative URLs to be used in media source attributes (img, audio, video, ...). // Default: false
 *             with_attribute_sanitizers?: Param|string|list<string|Param>,
 *             without_attribute_sanitizers?: Param|string|list<string|Param>,
 *             max_input_length?: int|Param, // The maximum length allowed for the sanitized input. // Default: 0
 *         }>,
 *     },
 *     webhook?: bool|array{ // Webhook configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         message_bus?: scalar|Param|null, // The message bus to use. // Default: "messenger.default_bus"
 *         event_header_name?: scalar|Param|null, // Default: "Webhook-Event"
 *         id_header_name?: scalar|Param|null, // Default: "Webhook-Id"
 *         signature_header_name?: scalar|Param|null, // Default: "Webhook-Signature"
 *         signing_algorithm?: scalar|Param|null, // Default: "sha256"
 *         routing?: array<array{ // Default: []
 *             service?: scalar|Param|null,
 *             secret?: scalar|Param|null, // The secret used to verify incoming request signatures. It must be set in production: with an empty value, depending on the parser, requests from any sender are accepted or every request is rejected. // Default: ""
 *         }>,
 *     },
 *     remote_event?: bool|array{ // RemoteEvent configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *     },
 *     json_streamer?: bool|array{ // JSON streamer configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         default_options?: array{
 *             include_null_properties?: bool|Param, // Encode the properties with null value // Default: false
 *             ...<string, mixed>
 *         },
 *     },
 * }
 * @psalm-type SecurityConfig = array{
 *     access_denied_url?: scalar|Param|null, // Default: null
 *     session_fixation_strategy?: "none"|"migrate"|"invalidate"|Param, // Default: "migrate"
 *     expose_security_errors?: \Symfony\Component\Security\Http\Authentication\ExposeSecurityLevel::None|\Symfony\Component\Security\Http\Authentication\ExposeSecurityLevel::AccountStatus|\Symfony\Component\Security\Http\Authentication\ExposeSecurityLevel::All|Param, // Default: "none"
 *     erase_credentials?: bool|Param, // Deprecated: Setting the "security.erase_credentials.erase_credentials" configuration option is deprecated. It will be removed in Symfony 9.0, as the "eraseCredentials()" method was removed in Symfony 8.0. // Default: true
 *     access_decision_manager?: array{
 *         strategy?: "affirmative"|"consensus"|"unanimous"|"priority"|Param,
 *         service?: scalar|Param|null,
 *         strategy_service?: scalar|Param|null,
 *         allow_if_all_abstain?: bool|Param, // Default: false
 *         allow_if_equal_granted_denied?: bool|Param, // Default: true
 *     },
 *     password_hashers?: array<Param|string|array{ // Default: []
 *         algorithm?: scalar|Param|null,
 *         migrate_from?: Param|string|list<scalar|Param|null>,
 *         hash_algorithm?: scalar|Param|null, // Name of hashing algorithm for PBKDF2 (i.e. sha256, sha512, etc..) See hash_algos() for a list of supported algorithms. // Default: "sha512"
 *         key_length?: scalar|Param|null, // Default: 40
 *         ignore_case?: bool|Param, // Default: false
 *         encode_as_base64?: bool|Param, // Default: true
 *         iterations?: scalar|Param|null, // Default: 5000
 *         cost?: int|Param|null, // Default: null
 *         memory_cost?: scalar|Param|null, // Default: null
 *         time_cost?: scalar|Param|null, // Default: null
 *         id?: scalar|Param|null,
 *     }>,
 *     providers?: array<array{ // Default: []
 *         id?: scalar|Param|null,
 *         chain?: array{
 *             providers?: Param|string|list<scalar|Param|null>,
 *         },
 *         memory?: array{
 *             users?: array<array{ // Default: []
 *                 password?: scalar|Param|null, // Default: null
 *                 roles?: Param|string|list<scalar|Param|null>,
 *             }>,
 *         },
 *         ldap?: array{
 *             service?: scalar|Param|null,
 *             base_dn?: scalar|Param|null,
 *             search_dn?: scalar|Param|null, // Default: null
 *             search_password?: scalar|Param|null, // Default: null
 *             extra_fields?: list<scalar|Param|null>,
 *             default_roles?: Param|string|list<scalar|Param|null>,
 *             role_fetcher?: scalar|Param|null, // Default: null
 *             uid_key?: scalar|Param|null, // Default: "sAMAccountName"
 *             filter?: scalar|Param|null, // Default: "({uid_key}={user_identifier})"
 *             password_attribute?: scalar|Param|null, // Default: null
 *         },
 *         entity?: array{
 *             class?: scalar|Param|null, // The full entity class name of your user class.
 *             property?: scalar|Param|null, // Default: null
 *             manager_name?: scalar|Param|null, // Default: null
 *         },
 *         lexik_jwt?: array{
 *             class?: scalar|Param|null, // Default: "Lexik\\Bundle\\JWTAuthenticationBundle\\Security\\User\\JWTUser"
 *         },
 *     }>,
 *     firewalls?: array<array{ // Default: []
 *         pattern?: scalar|Param|null,
 *         host?: scalar|Param|null,
 *         methods?: Param|string|list<scalar|Param|null>,
 *         security?: bool|Param, // Default: true
 *         user_checker?: scalar|Param|null, // The UserChecker to use when authenticating users in this firewall. // Default: "security.user_checker"
 *         request_matcher?: scalar|Param|null,
 *         access_denied_url?: scalar|Param|null,
 *         access_denied_handler?: scalar|Param|null,
 *         entry_point?: scalar|Param|null, // An enabled authenticator name or a service id that implements "Symfony\Component\Security\Http\EntryPoint\AuthenticationEntryPointInterface".
 *         provider?: scalar|Param|null,
 *         stateless?: bool|Param, // Default: false
 *         lazy?: bool|Param, // Default: false
 *         context?: scalar|Param|null,
 *         logout?: array{
 *             enable_csrf?: bool|Param|null, // Default: null
 *             csrf_token_id?: scalar|Param|null, // Default: "logout"
 *             csrf_parameter?: scalar|Param|null, // Default: "_csrf_token"
 *             csrf_token_manager?: scalar|Param|null,
 *             path?: scalar|Param|null, // Default: "/logout"
 *             target?: scalar|Param|null, // Default: "/"
 *             invalidate_session?: bool|Param, // Default: true
 *             clear_site_data?: Param|string|list<"*"|"cache"|"cookies"|"storage"|"clientHints"|"executionContexts"|"prefetchCache"|"prerenderCache"|Param>,
 *             delete_cookies?: Param|string|array<array{ // Default: []
 *                 path?: scalar|Param|null, // Default: null
 *                 domain?: scalar|Param|null, // Default: null
 *                 secure?: scalar|Param|null, // Default: false
 *                 samesite?: scalar|Param|null, // Default: null
 *                 partitioned?: scalar|Param|null, // Default: false
 *             }>,
 *         },
 *         switch_user?: array{
 *             provider?: scalar|Param|null,
 *             parameter?: scalar|Param|null, // Default: "_switch_user"
 *             role?: scalar|Param|null, // Default: "ROLE_ALLOWED_TO_SWITCH"
 *             target_route?: scalar|Param|null, // Default: null
 *         },
 *         required_badges?: list<scalar|Param|null>,
 *         custom_authenticators?: list<scalar|Param|null>,
 *         login_throttling?: array{
 *             limiter?: scalar|Param|null, // A service id implementing "Symfony\Component\HttpFoundation\RateLimiter\RequestRateLimiterInterface".
 *             max_attempts?: int|Param, // Default: 5
 *             interval?: scalar|Param|null, // Default: "1 minute"
 *             lock_factory?: scalar|Param|null, // The service ID of the lock factory used by the login rate limiter ("auto" to use the default one when the Lock component is configured, or null to disable locking). // Default: "auto"
 *             cache_pool?: string|Param, // The cache pool to use for storing the limiter state // Default: "cache.rate_limiter"
 *             storage_service?: string|Param|null, // The service ID of a custom storage implementation, this precedes any configured "cache_pool" // Default: null
 *         },
 *         x509?: array{
 *             provider?: scalar|Param|null,
 *             user?: scalar|Param|null, // Default: "SSL_CLIENT_S_DN_Email"
 *             credentials?: scalar|Param|null, // Default: "SSL_CLIENT_S_DN"
 *             user_identifier?: scalar|Param|null, // Default: "emailAddress"
 *         },
 *         remote_user?: array{
 *             provider?: scalar|Param|null,
 *             user?: scalar|Param|null, // Default: "REMOTE_USER"
 *         },
 *         jwt?: array{
 *             provider?: scalar|Param|null, // Default: null
 *             authenticator?: scalar|Param|null, // Default: "lexik_jwt_authentication.security.jwt_authenticator"
 *         },
 *         login_link?: array{
 *             check_route?: scalar|Param|null, // Route that will validate the login link - e.g. "app_login_link_verify".
 *             check_post_only?: scalar|Param|null, // If true, only HTTP POST requests to "check_route" will be handled by the authenticator. // Default: false
 *             signature_properties?: list<scalar|Param|null>,
 *             lifetime?: int|Param, // The lifetime of the login link in seconds. // Default: 600
 *             max_uses?: int|Param|null, // Max number of times a login link can be used - null means unlimited within lifetime. // Default: null
 *             used_link_cache?: scalar|Param|null, // Cache service id used to expired links of max_uses is set.
 *             success_handler?: scalar|Param|null, // A service id that implements Symfony\Component\Security\Http\Authentication\AuthenticationSuccessHandlerInterface.
 *             failure_handler?: scalar|Param|null, // A service id that implements Symfony\Component\Security\Http\Authentication\AuthenticationFailureHandlerInterface.
 *             provider?: scalar|Param|null, // The user provider to load users from.
 *             secret?: scalar|Param|null, // Default: "%kernel.secret%"
 *             always_use_default_target_path?: bool|Param, // Default: false
 *             default_target_path?: scalar|Param|null, // Default: "/"
 *             login_path?: scalar|Param|null, // Default: "/login"
 *             target_path_parameter?: scalar|Param|null, // Default: "_target_path"
 *             use_referer?: bool|Param, // Default: false
 *             failure_path?: scalar|Param|null, // Default: null
 *             failure_forward?: bool|Param, // Default: false
 *             failure_path_parameter?: scalar|Param|null, // Default: "_failure_path"
 *         },
 *         form_login?: array{
 *             provider?: scalar|Param|null,
 *             remember_me?: bool|Param, // Default: true
 *             success_handler?: scalar|Param|null,
 *             failure_handler?: scalar|Param|null,
 *             check_path?: scalar|Param|null, // Default: "/login_check"
 *             use_forward?: bool|Param, // Default: false
 *             login_path?: scalar|Param|null, // Default: "/login"
 *             username_parameter?: scalar|Param|null, // Default: "_username"
 *             password_parameter?: scalar|Param|null, // Default: "_password"
 *             csrf_parameter?: scalar|Param|null, // Default: "_csrf_token"
 *             csrf_token_id?: scalar|Param|null, // Default: "authenticate"
 *             enable_csrf?: bool|Param, // Default: false
 *             post_only?: bool|Param, // Default: true
 *             form_only?: bool|Param, // Default: false
 *             always_use_default_target_path?: bool|Param, // Default: false
 *             default_target_path?: scalar|Param|null, // Default: "/"
 *             target_path_parameter?: scalar|Param|null, // Default: "_target_path"
 *             use_referer?: bool|Param, // Default: false
 *             failure_path?: scalar|Param|null, // Default: null
 *             failure_forward?: bool|Param, // Default: false
 *             failure_path_parameter?: scalar|Param|null, // Default: "_failure_path"
 *         },
 *         form_login_ldap?: array{
 *             provider?: scalar|Param|null,
 *             remember_me?: bool|Param, // Default: true
 *             success_handler?: scalar|Param|null,
 *             failure_handler?: scalar|Param|null,
 *             check_path?: scalar|Param|null, // Default: "/login_check"
 *             use_forward?: bool|Param, // Default: false
 *             login_path?: scalar|Param|null, // Default: "/login"
 *             username_parameter?: scalar|Param|null, // Default: "_username"
 *             password_parameter?: scalar|Param|null, // Default: "_password"
 *             csrf_parameter?: scalar|Param|null, // Default: "_csrf_token"
 *             csrf_token_id?: scalar|Param|null, // Default: "authenticate"
 *             enable_csrf?: bool|Param, // Default: false
 *             post_only?: bool|Param, // Default: true
 *             form_only?: bool|Param, // Default: false
 *             always_use_default_target_path?: bool|Param, // Default: false
 *             default_target_path?: scalar|Param|null, // Default: "/"
 *             target_path_parameter?: scalar|Param|null, // Default: "_target_path"
 *             use_referer?: bool|Param, // Default: false
 *             failure_path?: scalar|Param|null, // Default: null
 *             failure_forward?: bool|Param, // Default: false
 *             failure_path_parameter?: scalar|Param|null, // Default: "_failure_path"
 *             service?: scalar|Param|null, // Default: "ldap"
 *             dn_string?: scalar|Param|null, // Default: "{user_identifier}"
 *             query_string?: scalar|Param|null,
 *             search_dn?: scalar|Param|null, // Default: ""
 *             search_password?: scalar|Param|null, // Default: ""
 *         },
 *         json_login?: array{
 *             provider?: scalar|Param|null,
 *             remember_me?: bool|Param, // Default: true
 *             success_handler?: scalar|Param|null,
 *             failure_handler?: scalar|Param|null,
 *             check_path?: scalar|Param|null, // Default: "/login_check"
 *             use_forward?: bool|Param, // Default: false
 *             login_path?: scalar|Param|null, // Default: "/login"
 *             username_path?: scalar|Param|null, // Default: "username"
 *             password_path?: scalar|Param|null, // Default: "password"
 *         },
 *         json_login_ldap?: array{
 *             provider?: scalar|Param|null,
 *             remember_me?: bool|Param, // Default: true
 *             success_handler?: scalar|Param|null,
 *             failure_handler?: scalar|Param|null,
 *             check_path?: scalar|Param|null, // Default: "/login_check"
 *             use_forward?: bool|Param, // Default: false
 *             login_path?: scalar|Param|null, // Default: "/login"
 *             username_path?: scalar|Param|null, // Default: "username"
 *             password_path?: scalar|Param|null, // Default: "password"
 *             service?: scalar|Param|null, // Default: "ldap"
 *             dn_string?: scalar|Param|null, // Default: "{user_identifier}"
 *             query_string?: scalar|Param|null,
 *             search_dn?: scalar|Param|null, // Default: ""
 *             search_password?: scalar|Param|null, // Default: ""
 *         },
 *         access_token?: array{
 *             provider?: scalar|Param|null,
 *             remember_me?: bool|Param, // Default: true
 *             success_handler?: scalar|Param|null,
 *             failure_handler?: scalar|Param|null,
 *             realm?: scalar|Param|null, // Default: null
 *             token_extractors?: Param|string|list<scalar|Param|null>,
 *             token_handler?: Param|string|array{
 *                 id?: scalar|Param|null,
 *                 oidc_user_info?: Param|string|array{
 *                     base_uri?: scalar|Param|null, // Base URI of the userinfo endpoint on the OIDC server, or the OIDC server URI to use the discovery (require "discovery" to be configured). The latter must end with a slash when it has a path, as the discovery path is resolved against it as a relative URL.
 *                     discovery?: array{ // Enable the OIDC discovery.
 *                         cache?: array{
 *                             id?: scalar|Param|null, // Cache service id to use to cache the OIDC discovery configuration.
 *                         },
 *                     },
 *                     claim?: scalar|Param|null, // Claim which contains the user identifier (e.g. sub, email, etc.). // Default: "sub"
 *                     client?: scalar|Param|null, // HttpClient service id to use to call the OIDC server.
 *                 },
 *                 oidc?: array{
 *                     discovery?: array{ // Enable the OIDC discovery.
 *                         base_uri?: Param|string|list<scalar|Param|null>,
 *                         cache?: array{
 *                             id?: scalar|Param|null, // Cache service id to use to cache the OIDC discovery configuration.
 *                         },
 *                         enforce_key_usage_verification?: bool|Param, // When enabled (default), only keys explicitly designated for signature (via "use":"sig" or a "key_ops" entry containing "sign"/"verify") are accepted. When disabled, keys without any usage designation are also accepted; keys explicitly restricted to encryption are still rejected. // Default: true
 *                     },
 *                     claim?: scalar|Param|null, // Claim which contains the user identifier (e.g.: sub, email..). // Default: "sub"
 *                     audience?: scalar|Param|null, // Audience set in the token, for validation purpose.
 *                     issuers?: list<scalar|Param|null>,
 *                     algorithms?: list<scalar|Param|null>,
 *                     keyset?: scalar|Param|null, // JSON-encoded JWKSet used to sign the token (must contain a list of valid public keys).
 *                     encryption?: bool|array{
 *                         enabled?: bool|Param, // Resolved at compile time // Default: false
 *                         enforce?: bool|Param, // When enabled, the token shall be encrypted. // Default: false
 *                         algorithms?: list<scalar|Param|null>,
 *                         keyset?: scalar|Param|null, // JSON-encoded JWKSet used to decrypt the token (must contain a list of valid private keys).
 *                     },
 *                 },
 *                 cas?: array{
 *                     validation_url?: scalar|Param|null, // CAS server validation URL
 *                     prefix?: scalar|Param|null, // CAS prefix // Default: "cas"
 *                     http_client?: scalar|Param|null, // HTTP Client service // Default: null
 *                 },
 *                 oauth2?: scalar|Param|null,
 *             },
 *         },
 *         http_basic?: array{
 *             provider?: scalar|Param|null,
 *             realm?: scalar|Param|null, // Default: "Secured Area"
 *         },
 *         http_basic_ldap?: array{
 *             provider?: scalar|Param|null,
 *             realm?: scalar|Param|null, // Default: "Secured Area"
 *             service?: scalar|Param|null, // Default: "ldap"
 *             dn_string?: scalar|Param|null, // Default: "{user_identifier}"
 *             query_string?: scalar|Param|null,
 *             search_dn?: scalar|Param|null, // Default: ""
 *             search_password?: scalar|Param|null, // Default: ""
 *         },
 *         remember_me?: array{
 *             secret?: scalar|Param|null, // Default: "%kernel.secret%"
 *             service?: scalar|Param|null,
 *             user_providers?: Param|string|list<scalar|Param|null>,
 *             catch_exceptions?: bool|Param, // Default: true
 *             signature_properties?: list<scalar|Param|null>,
 *             token_provider?: Param|string|array{
 *                 service?: scalar|Param|null, // The service ID of a custom remember-me token provider.
 *                 doctrine?: bool|array{
 *                     enabled?: bool|Param, // Resolved at compile time // Default: false
 *                     connection?: scalar|Param|null, // Default: null
 *                 },
 *             },
 *             token_verifier?: scalar|Param|null, // The service ID of a custom rememberme token verifier.
 *             name?: scalar|Param|null, // Default: "REMEMBERME"
 *             lifetime?: int|Param, // Default: 31536000
 *             path?: scalar|Param|null, // Default: "/"
 *             domain?: scalar|Param|null, // Default: null
 *             secure?: true|false|"auto"|Param, // Defaults to the value of "framework.session.cookie_secure", or to "auto".
 *             httponly?: bool|Param, // Default: true
 *             samesite?: null|"lax"|"strict"|"none"|Param, // Defaults to the value of "framework.session.cookie_samesite", or to "lax".
 *             always_remember_me?: bool|Param, // Default: false
 *             remember_me_parameter?: scalar|Param|null, // Default: "_remember_me"
 *         },
 *     }>,
 *     access_control?: list<array{ // Default: []
 *         request_matcher?: scalar|Param|null, // Default: null
 *         requires_channel?: scalar|Param|null, // Default: null
 *         path?: scalar|Param|null, // Use the urldecoded format. // Default: null
 *         host?: scalar|Param|null, // Default: null
 *         port?: int|Param|null, // Default: null
 *         ips?: Param|string|list<scalar|Param|null>,
 *         attributes?: array<scalar|Param|null>,
 *         route?: scalar|Param|null, // Default: null
 *         methods?: Param|string|list<scalar|Param|null>,
 *         allow_if?: scalar|Param|null, // Default: null
 *         roles?: Param|string|list<scalar|Param|null>,
 *     }>,
 *     role_hierarchy?: array<Param|string|list<scalar|Param|null>>,
 * }
 * @psalm-type MercureConfig = array{
 *     hubs?: array<array{ // Default: []
 *         url?: scalar|Param|null, // URL of the hub's publish endpoint. Leave empty to publish through FrankenPHP's built-in Mercure hub. // Default: null
 *         public_url?: scalar|Param|null, // URL of the hub's public endpoint // Default: null
 *         publisher?: array{ // Configuration of the JSON Web Token used to publish to this hub. Use with "subscriber" to sign publisher and subscriber tokens with different keys.
 *             value?: scalar|Param|null, // JSON Web Token to use to publish to this hub.
 *             provider?: scalar|Param|null, // The ID of a service implementing TokenProviderInterface.
 *             factory?: scalar|Param|null, // The ID of a service implementing TokenFactoryInterface, used to create the JSON Web Token.
 *             topics?: list<scalar|Param|null>,
 *             secret?: scalar|Param|null, // The JWT Secret to use.
 *             passphrase?: scalar|Param|null, // The JWT secret passphrase. // Default: ""
 *             algorithm?: scalar|Param|null, // The algorithm to use to sign the JWT. With "secret", one of LcobucciFactory::SIGN_ALGORITHMS ("hmac.sha256", the default). With "jwks_uri", a JWA name from WebTokenFactory::SIGN_ALGORITHMS ("HS256", the default).
 *             jwks_uri?: scalar|Param|null, // URL of a JSON Web Key Set (JWKS) to fetch the signing key from, instead of "secret". Requires "protocol_version: 1.0" and "web-token/jwt-library".
 *             key_id?: scalar|Param|null, // The "kid" of the key to select from "jwks_uri", required when the key set holds more than one matching key.
 *             claims?: array<mixed>,
 *         },
 *         subscriber?: array{ // Configuration of the JSON Web Tokens created for subscribers (e.g. the authorization cookie).
 *             factory?: scalar|Param|null, // The ID of a service implementing TokenFactoryInterface, used to create the JSON Web Tokens.
 *             secret?: scalar|Param|null, // The JWT Secret to use.
 *             passphrase?: scalar|Param|null, // The JWT secret passphrase. // Default: ""
 *             algorithm?: scalar|Param|null, // The algorithm to use to sign the JWT. With "secret", one of LcobucciFactory::SIGN_ALGORITHMS ("hmac.sha256", the default). With "jwks_uri", a JWA name from WebTokenFactory::SIGN_ALGORITHMS ("HS256", the default).
 *             jwks_uri?: scalar|Param|null, // URL of a JSON Web Key Set (JWKS) to fetch the signing key from, instead of "secret". Requires "protocol_version: 1.0" and "web-token/jwt-library".
 *             key_id?: scalar|Param|null, // The "kid" of the key to select from "jwks_uri", required when the key set holds more than one matching key.
 *             claims?: array<mixed>,
 *         },
 *         jwt?: Param|string|array{ // JSON Web Token configuration.
 *             value?: scalar|Param|null, // JSON Web Token to use to publish to this hub.
 *             provider?: scalar|Param|null, // The ID of a service to call to provide the JSON Web Token.
 *             factory?: scalar|Param|null, // The ID of a service to call to create the JSON Web Token.
 *             publish?: list<scalar|Param|null>,
 *             subscribe?: list<scalar|Param|null>,
 *             secret?: scalar|Param|null, // The JWT Secret to use.
 *             passphrase?: scalar|Param|null, // The JWT secret passphrase. // Default: ""
 *             algorithm?: scalar|Param|null, // The algorithm to use to sign the JWT. With "secret", one of LcobucciFactory::SIGN_ALGORITHMS ("hmac.sha256", the default). With "jwks_uri", a JWA name from WebTokenFactory::SIGN_ALGORITHMS ("HS256", the default).
 *             jwks_uri?: scalar|Param|null, // URL of a JSON Web Key Set (JWKS) to fetch the signing key from, instead of "secret". Requires "protocol_version: 1.0" and "web-token/jwt-library".
 *             key_id?: scalar|Param|null, // The "kid" of the key to select from "jwks_uri", required when the key set holds more than one matching key.
 *             claims?: array<mixed>,
 *         },
 *         jwt_provider?: scalar|Param|null, // Deprecated: The child node "jwt_provider" at path "mercure.hubs..jwt_provider" is deprecated, use "jwt.provider" instead. // The ID of a service to call to generate the JSON Web Token.
 *         bus?: scalar|Param|null, // Name of the Messenger bus where the handler for this hub must be registered. Default to the default bus if Messenger is enabled.
 *         http_client?: scalar|Param|null, // The ID of the HTTP client service to publish to this hub with, e.g. a scoped client with a short timeout. Defaults to "http_client".
 *         protocol_version?: value-of<\Symfony\Component\Mercure\ProtocolVersion>|\Symfony\Component\Mercure\ProtocolVersion|Param, // The Mercure protocol version spoken by this hub: "1.0" (default) or "0.x". Affects the default cookie name, the JWT claim shape built by "jwt.secret", and how the mercure() Twig function interprets matcher-typed topics. // Default: "1.0"
 *         cookie_name?: scalar|Param|null, // Name of the subscriber authorization cookie. Defaults to a value computed from "protocol_version" when not set: "__Secure-mercure_access_token" for "1.0" ("mercure_access_token" in debug mode, matching the hub's "playground" mode), "mercureAuthorization" for "0.x". // Default: null
 *     }>,
 *     default_hub?: scalar|Param|null,
 *     default_cookie_lifetime?: int|Param|null, // Default lifetime of the cookie containing the JWT, in seconds. Defaults to the value of "framework.session.cookie_lifetime". // Default: null
 *     enable_profiler?: bool|Param, // Deprecated: The child node "enable_profiler" at path "mercure.enable_profiler" is deprecated. // Enable Symfony Web Profiler integration.
 * }
 * @psalm-type TwigConfig = array{
 *     form_themes?: list<scalar|Param|null>,
 *     globals?: array<array{ // Default: []
 *         id?: scalar|Param|null,
 *         type?: scalar|Param|null,
 *         value?: mixed,
 *         ...<string, mixed>
 *     }>,
 *     autoescape_service?: scalar|Param|null, // Default: null
 *     autoescape_service_method?: scalar|Param|null, // Default: null
 *     cache?: scalar|Param|null, // Default: true
 *     charset?: scalar|Param|null, // Default: "%kernel.charset%"
 *     debug?: bool|Param, // Default: "%kernel.debug%"
 *     strict_variables?: bool|Param, // Default: "%kernel.debug%"
 *     auto_reload?: scalar|Param|null,
 *     optimizations?: int|Param,
 *     default_path?: scalar|Param|null, // The default path used to load templates. // Default: "%kernel.project_dir%/templates"
 *     file_name_pattern?: Param|string|list<scalar|Param|null>,
 *     paths?: array<mixed>,
 *     date?: array{ // The default format options used by the date filter.
 *         format?: scalar|Param|null, // Default: "F j, Y H:i"
 *         interval_format?: scalar|Param|null, // Default: "%d days"
 *         timezone?: scalar|Param|null, // The timezone used when formatting dates, when set to null, the timezone returned by date_default_timezone_get() is used. // Default: null
 *     },
 *     number_format?: array{ // The default format options for the number_format filter.
 *         decimals?: int|Param, // Default: 0
 *         decimal_point?: scalar|Param|null, // Default: "."
 *         thousands_separator?: scalar|Param|null, // Default: ","
 *     },
 *     mailer?: array{
 *         html_to_text_converter?: scalar|Param|null, // A service implementing the "Symfony\Component\Mime\HtmlToTextConverter\HtmlToTextConverterInterface". // Default: null
 *     },
 * }
 * @psalm-type DoctrineConfig = array{
 *     dbal?: array{
 *         default_connection?: scalar|Param|null,
 *         types?: array<Param|string|array{ // Default: []
 *             class?: scalar|Param|null,
 *         }>,
 *         driver_schemes?: array<scalar|Param|null>,
 *         connections?: array<array{ // Default: []
 *             url?: scalar|Param|null, // A URL with connection information; any parameter value parsed from this string will override explicitly set parameters
 *             dbname?: scalar|Param|null,
 *             host?: scalar|Param|null, // Defaults to "localhost" at runtime.
 *             port?: scalar|Param|null, // Defaults to null at runtime.
 *             user?: scalar|Param|null, // Defaults to "root" at runtime.
 *             password?: scalar|Param|null, // Defaults to null at runtime.
 *             dbname_suffix?: scalar|Param|null, // Adds the given suffix to the configured database name, this option has no effects for the SQLite platform
 *             application_name?: scalar|Param|null,
 *             charset?: scalar|Param|null,
 *             path?: scalar|Param|null,
 *             memory?: bool|Param,
 *             unix_socket?: scalar|Param|null, // The unix socket to use for MySQL
 *             persistent?: bool|Param, // True to use as persistent connection for the ibm_db2 driver
 *             protocol?: scalar|Param|null, // The protocol to use for the ibm_db2 driver (default to TCPIP if omitted)
 *             service?: bool|Param, // True to use SERVICE_NAME as connection parameter instead of SID for Oracle
 *             servicename?: scalar|Param|null, // Overrules dbname parameter if given and used as SERVICE_NAME or SID connection parameter for Oracle depending on the service parameter.
 *             sessionMode?: scalar|Param|null, // The session mode to use for the oci8 driver
 *             server?: scalar|Param|null, // The name of a running database server to connect to for SQL Anywhere.
 *             default_dbname?: scalar|Param|null, // Override the default database (postgres) to connect to for PostgreSQL connection.
 *             sslmode?: scalar|Param|null, // Determines whether or with what priority a SSL TCP/IP connection will be negotiated with the server for PostgreSQL.
 *             sslrootcert?: scalar|Param|null, // The name of a file containing SSL certificate authority (CA) certificate(s). If the file exists, the server's certificate will be verified to be signed by one of these authorities.
 *             sslcert?: scalar|Param|null, // The path to the SSL client certificate file for PostgreSQL.
 *             sslkey?: scalar|Param|null, // The path to the SSL client key file for PostgreSQL.
 *             sslcrl?: scalar|Param|null, // The file name of the SSL certificate revocation list for PostgreSQL.
 *             pooled?: bool|Param, // True to use a pooled server with the oci8/pdo_oracle driver
 *             MultipleActiveResultSets?: bool|Param, // Configuring MultipleActiveResultSets for the pdo_sqlsrv driver
 *             instancename?: scalar|Param|null, // Optional parameter, complete whether to add the INSTANCE_NAME parameter in the connection. It is generally used to connect to an Oracle RAC server to select the name of a particular instance.
 *             connectstring?: scalar|Param|null, // Complete Easy Connect connection descriptor, see https://docs.oracle.com/database/121/NETAG/naming.htm.When using this option, you will still need to provide the user and password parameters, but the other parameters will no longer be used. Note that when using this parameter, the getHost and getPort methods from Doctrine\DBAL\Connection will no longer function as expected.
 *             driver?: scalar|Param|null, // Default: "pdo_mysql"
 *             auto_commit?: bool|Param,
 *             schema_filter?: scalar|Param|null,
 *             logging?: bool|Param, // Default: true
 *             profiling?: bool|Param, // Default: true
 *             profiling_collect_backtrace?: bool|Param, // Enables collecting backtraces when profiling is enabled // Default: false
 *             profiling_collect_schema_errors?: bool|Param, // Enables collecting schema errors when profiling is enabled // Default: true
 *             server_version?: scalar|Param|null,
 *             idle_connection_ttl?: int|Param, // Default: 600
 *             driver_class?: scalar|Param|null,
 *             wrapper_class?: scalar|Param|null,
 *             keep_replica?: bool|Param,
 *             options?: array<mixed>,
 *             mapping_types?: array<scalar|Param|null>,
 *             default_table_options?: array<scalar|Param|null>,
 *             schema_manager_factory?: scalar|Param|null, // Default: "doctrine.dbal.default_schema_manager_factory"
 *             result_cache?: scalar|Param|null,
 *             replicas?: array<array{ // Default: []
 *                 url?: scalar|Param|null, // A URL with connection information; any parameter value parsed from this string will override explicitly set parameters
 *                 dbname?: scalar|Param|null,
 *                 host?: scalar|Param|null, // Defaults to "localhost" at runtime.
 *                 port?: scalar|Param|null, // Defaults to null at runtime.
 *                 user?: scalar|Param|null, // Defaults to "root" at runtime.
 *                 password?: scalar|Param|null, // Defaults to null at runtime.
 *                 dbname_suffix?: scalar|Param|null, // Adds the given suffix to the configured database name, this option has no effects for the SQLite platform
 *                 application_name?: scalar|Param|null,
 *                 charset?: scalar|Param|null,
 *                 path?: scalar|Param|null,
 *                 memory?: bool|Param,
 *                 unix_socket?: scalar|Param|null, // The unix socket to use for MySQL
 *                 persistent?: bool|Param, // True to use as persistent connection for the ibm_db2 driver
 *                 protocol?: scalar|Param|null, // The protocol to use for the ibm_db2 driver (default to TCPIP if omitted)
 *                 service?: bool|Param, // True to use SERVICE_NAME as connection parameter instead of SID for Oracle
 *                 servicename?: scalar|Param|null, // Overrules dbname parameter if given and used as SERVICE_NAME or SID connection parameter for Oracle depending on the service parameter.
 *                 sessionMode?: scalar|Param|null, // The session mode to use for the oci8 driver
 *                 server?: scalar|Param|null, // The name of a running database server to connect to for SQL Anywhere.
 *                 default_dbname?: scalar|Param|null, // Override the default database (postgres) to connect to for PostgreSQL connection.
 *                 sslmode?: scalar|Param|null, // Determines whether or with what priority a SSL TCP/IP connection will be negotiated with the server for PostgreSQL.
 *                 sslrootcert?: scalar|Param|null, // The name of a file containing SSL certificate authority (CA) certificate(s). If the file exists, the server's certificate will be verified to be signed by one of these authorities.
 *                 sslcert?: scalar|Param|null, // The path to the SSL client certificate file for PostgreSQL.
 *                 sslkey?: scalar|Param|null, // The path to the SSL client key file for PostgreSQL.
 *                 sslcrl?: scalar|Param|null, // The file name of the SSL certificate revocation list for PostgreSQL.
 *                 pooled?: bool|Param, // True to use a pooled server with the oci8/pdo_oracle driver
 *                 MultipleActiveResultSets?: bool|Param, // Configuring MultipleActiveResultSets for the pdo_sqlsrv driver
 *                 instancename?: scalar|Param|null, // Optional parameter, complete whether to add the INSTANCE_NAME parameter in the connection. It is generally used to connect to an Oracle RAC server to select the name of a particular instance.
 *                 connectstring?: scalar|Param|null, // Complete Easy Connect connection descriptor, see https://docs.oracle.com/database/121/NETAG/naming.htm.When using this option, you will still need to provide the user and password parameters, but the other parameters will no longer be used. Note that when using this parameter, the getHost and getPort methods from Doctrine\DBAL\Connection will no longer function as expected.
 *                 ...<string, mixed>
 *             }>,
 *             ...<string, mixed>
 *         }>,
 *     }|array{
 *         default_connection?: scalar|Param|null,
 *         types?: array<Param|string|array{ // Default: []
 *             class?: scalar|Param|null,
 *         }>,
 *         driver_schemes?: array<scalar|Param|null>,
 *         url?: scalar|Param|null, // A URL with connection information; any parameter value parsed from this string will override explicitly set parameters
 *         dbname?: scalar|Param|null,
 *         host?: scalar|Param|null, // Defaults to "localhost" at runtime.
 *         port?: scalar|Param|null, // Defaults to null at runtime.
 *         user?: scalar|Param|null, // Defaults to "root" at runtime.
 *         password?: scalar|Param|null, // Defaults to null at runtime.
 *         dbname_suffix?: scalar|Param|null, // Adds the given suffix to the configured database name, this option has no effects for the SQLite platform
 *         application_name?: scalar|Param|null,
 *         charset?: scalar|Param|null,
 *         path?: scalar|Param|null,
 *         memory?: bool|Param,
 *         unix_socket?: scalar|Param|null, // The unix socket to use for MySQL
 *         persistent?: bool|Param, // True to use as persistent connection for the ibm_db2 driver
 *         protocol?: scalar|Param|null, // The protocol to use for the ibm_db2 driver (default to TCPIP if omitted)
 *         service?: bool|Param, // True to use SERVICE_NAME as connection parameter instead of SID for Oracle
 *         servicename?: scalar|Param|null, // Overrules dbname parameter if given and used as SERVICE_NAME or SID connection parameter for Oracle depending on the service parameter.
 *         sessionMode?: scalar|Param|null, // The session mode to use for the oci8 driver
 *         server?: scalar|Param|null, // The name of a running database server to connect to for SQL Anywhere.
 *         default_dbname?: scalar|Param|null, // Override the default database (postgres) to connect to for PostgreSQL connection.
 *         sslmode?: scalar|Param|null, // Determines whether or with what priority a SSL TCP/IP connection will be negotiated with the server for PostgreSQL.
 *         sslrootcert?: scalar|Param|null, // The name of a file containing SSL certificate authority (CA) certificate(s). If the file exists, the server's certificate will be verified to be signed by one of these authorities.
 *         sslcert?: scalar|Param|null, // The path to the SSL client certificate file for PostgreSQL.
 *         sslkey?: scalar|Param|null, // The path to the SSL client key file for PostgreSQL.
 *         sslcrl?: scalar|Param|null, // The file name of the SSL certificate revocation list for PostgreSQL.
 *         pooled?: bool|Param, // True to use a pooled server with the oci8/pdo_oracle driver
 *         MultipleActiveResultSets?: bool|Param, // Configuring MultipleActiveResultSets for the pdo_sqlsrv driver
 *         instancename?: scalar|Param|null, // Optional parameter, complete whether to add the INSTANCE_NAME parameter in the connection. It is generally used to connect to an Oracle RAC server to select the name of a particular instance.
 *         connectstring?: scalar|Param|null, // Complete Easy Connect connection descriptor, see https://docs.oracle.com/database/121/NETAG/naming.htm.When using this option, you will still need to provide the user and password parameters, but the other parameters will no longer be used. Note that when using this parameter, the getHost and getPort methods from Doctrine\DBAL\Connection will no longer function as expected.
 *         driver?: scalar|Param|null, // Default: "pdo_mysql"
 *         auto_commit?: bool|Param,
 *         schema_filter?: scalar|Param|null,
 *         logging?: bool|Param, // Default: true
 *         profiling?: bool|Param, // Default: true
 *         profiling_collect_backtrace?: bool|Param, // Enables collecting backtraces when profiling is enabled // Default: false
 *         profiling_collect_schema_errors?: bool|Param, // Enables collecting schema errors when profiling is enabled // Default: true
 *         server_version?: scalar|Param|null,
 *         idle_connection_ttl?: int|Param, // Default: 600
 *         driver_class?: scalar|Param|null,
 *         wrapper_class?: scalar|Param|null,
 *         keep_replica?: bool|Param,
 *         options?: array<mixed>,
 *         mapping_types?: array<scalar|Param|null>,
 *         default_table_options?: array<scalar|Param|null>,
 *         schema_manager_factory?: scalar|Param|null, // Default: "doctrine.dbal.default_schema_manager_factory"
 *         result_cache?: scalar|Param|null,
 *         replicas?: array<array{ // Default: []
 *             url?: scalar|Param|null, // A URL with connection information; any parameter value parsed from this string will override explicitly set parameters
 *             dbname?: scalar|Param|null,
 *             host?: scalar|Param|null, // Defaults to "localhost" at runtime.
 *             port?: scalar|Param|null, // Defaults to null at runtime.
 *             user?: scalar|Param|null, // Defaults to "root" at runtime.
 *             password?: scalar|Param|null, // Defaults to null at runtime.
 *             dbname_suffix?: scalar|Param|null, // Adds the given suffix to the configured database name, this option has no effects for the SQLite platform
 *             application_name?: scalar|Param|null,
 *             charset?: scalar|Param|null,
 *             path?: scalar|Param|null,
 *             memory?: bool|Param,
 *             unix_socket?: scalar|Param|null, // The unix socket to use for MySQL
 *             persistent?: bool|Param, // True to use as persistent connection for the ibm_db2 driver
 *             protocol?: scalar|Param|null, // The protocol to use for the ibm_db2 driver (default to TCPIP if omitted)
 *             service?: bool|Param, // True to use SERVICE_NAME as connection parameter instead of SID for Oracle
 *             servicename?: scalar|Param|null, // Overrules dbname parameter if given and used as SERVICE_NAME or SID connection parameter for Oracle depending on the service parameter.
 *             sessionMode?: scalar|Param|null, // The session mode to use for the oci8 driver
 *             server?: scalar|Param|null, // The name of a running database server to connect to for SQL Anywhere.
 *             default_dbname?: scalar|Param|null, // Override the default database (postgres) to connect to for PostgreSQL connection.
 *             sslmode?: scalar|Param|null, // Determines whether or with what priority a SSL TCP/IP connection will be negotiated with the server for PostgreSQL.
 *             sslrootcert?: scalar|Param|null, // The name of a file containing SSL certificate authority (CA) certificate(s). If the file exists, the server's certificate will be verified to be signed by one of these authorities.
 *             sslcert?: scalar|Param|null, // The path to the SSL client certificate file for PostgreSQL.
 *             sslkey?: scalar|Param|null, // The path to the SSL client key file for PostgreSQL.
 *             sslcrl?: scalar|Param|null, // The file name of the SSL certificate revocation list for PostgreSQL.
 *             pooled?: bool|Param, // True to use a pooled server with the oci8/pdo_oracle driver
 *             MultipleActiveResultSets?: bool|Param, // Configuring MultipleActiveResultSets for the pdo_sqlsrv driver
 *             instancename?: scalar|Param|null, // Optional parameter, complete whether to add the INSTANCE_NAME parameter in the connection. It is generally used to connect to an Oracle RAC server to select the name of a particular instance.
 *             connectstring?: scalar|Param|null, // Complete Easy Connect connection descriptor, see https://docs.oracle.com/database/121/NETAG/naming.htm.When using this option, you will still need to provide the user and password parameters, but the other parameters will no longer be used. Note that when using this parameter, the getHost and getPort methods from Doctrine\DBAL\Connection will no longer function as expected.
 *             ...<string, mixed>
 *         }>,
 *     },
 *     orm?: array{
 *         default_entity_manager?: scalar|Param|null,
 *         enable_native_lazy_objects?: bool|Param, // Deprecated: The "enable_native_lazy_objects" option is deprecated and will be removed in DoctrineBundle 4.0, as native lazy objects are now always enabled. // Default: true
 *         controller_resolver?: bool|array{
 *             enabled?: bool|Param, // Resolved at compile time // Default: true
 *             auto_mapping?: bool|Param, // Deprecated: The "doctrine.orm.controller_resolver.auto_mapping.auto_mapping" option is deprecated and will be removed in DoctrineBundle 4.0, as it only accepts `false` since 3.0. // Set to true to enable using route placeholders as lookup criteria when the primary key doesn't match the argument name // Default: false
 *             evict_cache?: bool|Param, // Set to true to fetch the entity from the database instead of using the cache, if any // Default: false
 *         },
 *         entity_managers?: array<array{ // Default: []
 *             query_cache_driver?: Param|string|array{
 *                 type?: scalar|Param|null, // Default: null
 *                 id?: scalar|Param|null,
 *                 pool?: scalar|Param|null,
 *             },
 *             metadata_cache_driver?: Param|string|array{
 *                 type?: scalar|Param|null, // Default: null
 *                 id?: scalar|Param|null,
 *                 pool?: scalar|Param|null,
 *             },
 *             result_cache_driver?: Param|string|array{
 *                 type?: scalar|Param|null, // Default: null
 *                 id?: scalar|Param|null,
 *                 pool?: scalar|Param|null,
 *             },
 *             entity_listeners?: array{
 *                 entities?: array<array{ // Default: []
 *                     listeners?: array<array{ // Default: []
 *                         events?: list<array{ // Default: []
 *                             type?: scalar|Param|null,
 *                             method?: scalar|Param|null, // Default: null
 *                         }>,
 *                     }>,
 *                 }>,
 *                 ...<string, mixed>
 *             },
 *             connection?: scalar|Param|null,
 *             class_metadata_factory_name?: scalar|Param|null, // Default: "Doctrine\\ORM\\Mapping\\ClassMetadataFactory"
 *             default_repository_class?: scalar|Param|null, // Default: "Doctrine\\ORM\\EntityRepository"
 *             auto_mapping?: scalar|Param|null, // Default: false
 *             auto_discover_entities?: bool|Param|null, // Registers all entity classes discovered by the container scan, removing the need for explicit "mappings". When not set, enabled if neither "mappings" nor "auto_mapping" is configured and Symfony 8.2 and doctrine/orm 3.6 are available. // Default: null
 *             naming_strategy?: scalar|Param|null, // Default: "doctrine.orm.naming_strategy.default"
 *             quote_strategy?: scalar|Param|null, // Default: "doctrine.orm.quote_strategy.default"
 *             typed_field_mapper?: scalar|Param|null, // Default: "doctrine.orm.typed_field_mapper.default"
 *             entity_listener_resolver?: scalar|Param|null, // Default: null
 *             fetch_mode_subselect_batch_size?: scalar|Param|null,
 *             use_schema_editor_api?: bool|Param|null, // Set to "true" or "false" to explicitly opt in or out of the schema editor API for schema generation. Requires doctrine/dbal 4.5 or higher and doctrine/orm 3.8 or higher. // Default: null
 *             repository_factory?: scalar|Param|null, // Default: "doctrine.orm.container_repository_factory"
 *             schema_ignore_classes?: list<scalar|Param|null>,
 *             validate_xml_mapping?: bool|Param, // Set to "true" to opt-in to the new mapping driver mode that was added in Doctrine ORM 2.14 and will be mandatory in ORM 3.0. See https://github.com/doctrine/orm/pull/6728. // Default: false
 *             second_level_cache?: array{
 *                 region_cache_driver?: Param|string|array{
 *                     type?: scalar|Param|null, // Default: null
 *                     id?: scalar|Param|null,
 *                     pool?: scalar|Param|null,
 *                 },
 *                 region_lock_lifetime?: scalar|Param|null, // Default: 60
 *                 log_enabled?: bool|Param, // Default: true
 *                 region_lifetime?: scalar|Param|null, // Default: 3600
 *                 enabled?: bool|Param, // Default: true
 *                 factory?: scalar|Param|null,
 *                 regions?: array<array{ // Default: []
 *                     cache_driver?: Param|string|array{
 *                         type?: scalar|Param|null, // Default: null
 *                         id?: scalar|Param|null,
 *                         pool?: scalar|Param|null,
 *                     },
 *                     lock_path?: scalar|Param|null, // Default: "%kernel.cache_dir%/doctrine/orm/slc/filelock"
 *                     lock_lifetime?: scalar|Param|null, // Default: 60
 *                     type?: scalar|Param|null, // Default: "default"
 *                     lifetime?: scalar|Param|null, // Default: null
 *                     service?: scalar|Param|null,
 *                     name?: scalar|Param|null,
 *                 }>,
 *                 loggers?: array<array{ // Default: []
 *                     name?: scalar|Param|null,
 *                     service?: scalar|Param|null,
 *                 }>,
 *             },
 *             hydrators?: array<scalar|Param|null>,
 *             mappings?: array<Param|bool|string|array{ // Default: []
 *                 mapping?: scalar|Param|null, // Default: true
 *                 type?: scalar|Param|null,
 *                 dir?: scalar|Param|null,
 *                 alias?: scalar|Param|null, // Deprecated: The "doctrine.orm.entity_managers..mappings..alias.alias" option is deprecated and will be removed in DoctrineBundle 4.0, as Doctrine ORM no longer supports entity namespace aliases.
 *                 prefix?: scalar|Param|null,
 *                 is_bundle?: bool|Param,
 *             }>,
 *             dql?: array{
 *                 string_functions?: array<scalar|Param|null>,
 *                 numeric_functions?: array<scalar|Param|null>,
 *                 datetime_functions?: array<scalar|Param|null>,
 *             },
 *             filters?: array<Param|string|array{ // Default: []
 *                 class?: scalar|Param|null,
 *                 enabled?: bool|Param, // Default: false
 *                 parameters?: array<mixed>,
 *                 ...<string, mixed>
 *             }>,
 *             identity_generation_preferences?: array<scalar|Param|null>,
 *         }>,
 *         resolve_target_entities?: array<scalar|Param|null>,
 *     }|array{
 *         default_entity_manager?: scalar|Param|null,
 *         enable_native_lazy_objects?: bool|Param, // Deprecated: The "enable_native_lazy_objects" option is deprecated and will be removed in DoctrineBundle 4.0, as native lazy objects are now always enabled. // Default: true
 *         controller_resolver?: bool|array{
 *             enabled?: bool|Param, // Resolved at compile time // Default: true
 *             auto_mapping?: bool|Param, // Deprecated: The "doctrine.orm.controller_resolver.auto_mapping.auto_mapping" option is deprecated and will be removed in DoctrineBundle 4.0, as it only accepts `false` since 3.0. // Set to true to enable using route placeholders as lookup criteria when the primary key doesn't match the argument name // Default: false
 *             evict_cache?: bool|Param, // Set to true to fetch the entity from the database instead of using the cache, if any // Default: false
 *         },
 *         resolve_target_entities?: array<scalar|Param|null>,
 *         query_cache_driver?: Param|string|array{
 *             type?: scalar|Param|null, // Default: null
 *             id?: scalar|Param|null,
 *             pool?: scalar|Param|null,
 *         },
 *         metadata_cache_driver?: Param|string|array{
 *             type?: scalar|Param|null, // Default: null
 *             id?: scalar|Param|null,
 *             pool?: scalar|Param|null,
 *         },
 *         result_cache_driver?: Param|string|array{
 *             type?: scalar|Param|null, // Default: null
 *             id?: scalar|Param|null,
 *             pool?: scalar|Param|null,
 *         },
 *         entity_listeners?: array{
 *             entities?: array<array{ // Default: []
 *                 listeners?: array<array{ // Default: []
 *                     events?: list<array{ // Default: []
 *                         type?: scalar|Param|null,
 *                         method?: scalar|Param|null, // Default: null
 *                     }>,
 *                 }>,
 *             }>,
 *             ...<string, mixed>
 *         },
 *         connection?: scalar|Param|null,
 *         class_metadata_factory_name?: scalar|Param|null, // Default: "Doctrine\\ORM\\Mapping\\ClassMetadataFactory"
 *         default_repository_class?: scalar|Param|null, // Default: "Doctrine\\ORM\\EntityRepository"
 *         auto_mapping?: scalar|Param|null, // Default: false
 *         auto_discover_entities?: bool|Param|null, // Registers all entity classes discovered by the container scan, removing the need for explicit "mappings". When not set, enabled if neither "mappings" nor "auto_mapping" is configured and Symfony 8.2 and doctrine/orm 3.6 are available. // Default: null
 *         naming_strategy?: scalar|Param|null, // Default: "doctrine.orm.naming_strategy.default"
 *         quote_strategy?: scalar|Param|null, // Default: "doctrine.orm.quote_strategy.default"
 *         typed_field_mapper?: scalar|Param|null, // Default: "doctrine.orm.typed_field_mapper.default"
 *         entity_listener_resolver?: scalar|Param|null, // Default: null
 *         fetch_mode_subselect_batch_size?: scalar|Param|null,
 *         use_schema_editor_api?: bool|Param|null, // Set to "true" or "false" to explicitly opt in or out of the schema editor API for schema generation. Requires doctrine/dbal 4.5 or higher and doctrine/orm 3.8 or higher. // Default: null
 *         repository_factory?: scalar|Param|null, // Default: "doctrine.orm.container_repository_factory"
 *         schema_ignore_classes?: list<scalar|Param|null>,
 *         validate_xml_mapping?: bool|Param, // Set to "true" to opt-in to the new mapping driver mode that was added in Doctrine ORM 2.14 and will be mandatory in ORM 3.0. See https://github.com/doctrine/orm/pull/6728. // Default: false
 *         second_level_cache?: array{
 *             region_cache_driver?: Param|string|array{
 *                 type?: scalar|Param|null, // Default: null
 *                 id?: scalar|Param|null,
 *                 pool?: scalar|Param|null,
 *             },
 *             region_lock_lifetime?: scalar|Param|null, // Default: 60
 *             log_enabled?: bool|Param, // Default: true
 *             region_lifetime?: scalar|Param|null, // Default: 3600
 *             enabled?: bool|Param, // Default: true
 *             factory?: scalar|Param|null,
 *             regions?: array<array{ // Default: []
 *                 cache_driver?: Param|string|array{
 *                     type?: scalar|Param|null, // Default: null
 *                     id?: scalar|Param|null,
 *                     pool?: scalar|Param|null,
 *                 },
 *                 lock_path?: scalar|Param|null, // Default: "%kernel.cache_dir%/doctrine/orm/slc/filelock"
 *                 lock_lifetime?: scalar|Param|null, // Default: 60
 *                 type?: scalar|Param|null, // Default: "default"
 *                 lifetime?: scalar|Param|null, // Default: null
 *                 service?: scalar|Param|null,
 *                 name?: scalar|Param|null,
 *             }>,
 *             loggers?: array<array{ // Default: []
 *                 name?: scalar|Param|null,
 *                 service?: scalar|Param|null,
 *             }>,
 *         },
 *         hydrators?: array<scalar|Param|null>,
 *         mappings?: array<Param|bool|string|array{ // Default: []
 *             mapping?: scalar|Param|null, // Default: true
 *             type?: scalar|Param|null,
 *             dir?: scalar|Param|null,
 *             alias?: scalar|Param|null, // Deprecated: The "doctrine.orm.entity_managers..mappings..alias.alias" option is deprecated and will be removed in DoctrineBundle 4.0, as Doctrine ORM no longer supports entity namespace aliases.
 *             prefix?: scalar|Param|null,
 *             is_bundle?: bool|Param,
 *         }>,
 *         dql?: array{
 *             string_functions?: array<scalar|Param|null>,
 *             numeric_functions?: array<scalar|Param|null>,
 *             datetime_functions?: array<scalar|Param|null>,
 *         },
 *         filters?: array<Param|string|array{ // Default: []
 *             class?: scalar|Param|null,
 *             enabled?: bool|Param, // Default: false
 *             parameters?: array<mixed>,
 *             ...<string, mixed>
 *         }>,
 *         identity_generation_preferences?: array<scalar|Param|null>,
 *     },
 * }
 * @psalm-type ApiPlatformConfig = array{
 *     title?: scalar|Param|null, // The title of the API. // Default: ""
 *     description?: scalar|Param|null, // The description of the API. // Default: ""
 *     version?: scalar|Param|null, // The version of the API. // Default: "0.0.0"
 *     show_webby?: bool|Param, // If true, show Webby on the documentation page // Default: true
 *     use_symfony_listeners?: bool|Param, // Uses Symfony event listeners instead of the ApiPlatform\Symfony\Controller\MainController. // Default: false
 *     name_converter?: scalar|Param|null, // Specify a name converter to use. // Default: null
 *     asset_package?: scalar|Param|null, // Specify an asset package name to use. // Default: null
 *     path_segment_name_generator?: scalar|Param|null, // Specify a path name generator to use. // Default: "api_platform.metadata.path_segment_name_generator.underscore"
 *     inflector?: scalar|Param|null, // Specify an inflector to use. // Default: "api_platform.metadata.inflector"
 *     validator?: array{
 *         serialize_payload_fields?: mixed, // Set to null to serialize all payload fields when a validation error is thrown, or set the fields you want to include explicitly. // Default: []
 *     },
 *     jsonapi?: array{
 *         use_iri_as_id?: bool|Param, // Set to true to use IRIs instead of entity identifiers as the "id" field in JSON:API responses. Defaults to false, which uses the entity identifier and exposes the IRI as "links.self". // Default: false
 *         allow_client_generated_id?: bool|Param, // Allow client-generated IDs on JSON:API POST per https://jsonapi.org/format/#crud-creating-client-ids. Off by default to prevent id spoofing on public endpoints. // Default: false
 *     },
 *     eager_loading?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         fetch_partial?: bool|Param, // Fetch only partial data according to serialization groups. If enabled, Doctrine ORM entities will not work as expected if any of the other fields are used. // Default: false
 *         max_joins?: int|Param, // Max number of joined relations before EagerLoading throws a RuntimeException // Default: 30
 *         force_eager?: bool|Param, // Force join on every relation. If disabled, it will only join relations having the EAGER fetch mode. // Default: true
 *     },
 *     handle_symfony_errors?: bool|Param, // Allows to handle symfony exceptions. // Default: false
 *     enable_swagger?: bool|Param, // Enable the Swagger documentation and export. // Default: true
 *     enable_json_streamer?: bool|Param, // Enable json streamer. // Default: false
 *     enable_swagger_ui?: bool|Param, // Enable Swagger UI // Default: true
 *     enable_re_doc?: bool|Param, // Enable ReDoc // Default: true
 *     enable_scalar?: bool|Param, // Enable Scalar API Reference // Default: true
 *     enable_entrypoint?: bool|Param, // Enable the entrypoint // Default: true
 *     enable_docs?: bool|Param, // Enable the docs // Default: true
 *     enable_head_request_optimization?: bool|Param, // Skip response body construction on HEAD requests so collections are not iterated. Disable to process HEAD identically to GET. // Default: true
 *     enable_profiler?: bool|Param, // Enable the data collector and the WebProfilerBundle integration. // Default: true
 *     enable_phpdoc_parser?: bool|Param, // Enable resource metadata collector using PHPStan PhpDocParser. // Default: true
 *     collection?: array{
 *         exists_parameter_name?: scalar|Param|null, // The name of the query parameter to filter on nullable field values. // Default: "exists"
 *         order?: scalar|Param|null, // The default order of results. // Default: "ASC"
 *         order_parameter_name?: scalar|Param|null, // The name of the query parameter to order results. // Default: "order"
 *         order_nulls_comparison?: "nulls_smallest"|"nulls_largest"|"nulls_always_first"|"nulls_always_last"|Param|null, // The nulls comparison strategy. // Default: null
 *         pagination?: bool|array{
 *             enabled?: bool|Param, // Resolved at compile time // Default: true
 *             page_parameter_name?: scalar|Param|null, // The default name of the parameter handling the page number. // Default: "page"
 *             enabled_parameter_name?: scalar|Param|null, // The name of the query parameter to enable or disable pagination. // Default: "pagination"
 *             items_per_page_parameter_name?: scalar|Param|null, // The name of the query parameter to set the number of items per page. // Default: "itemsPerPage"
 *             partial_parameter_name?: scalar|Param|null, // The name of the query parameter to enable or disable partial pagination. // Default: "partial"
 *         },
 *     },
 *     mapping?: array{
 *         imports?: list<scalar|Param|null>,
 *         paths?: list<scalar|Param|null>,
 *     },
 *     serializer?: array{
 *         hydra_prefix?: bool|Param, // Use the "hydra:" prefix. // Default: false
 *     },
 *     doctrine?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *     },
 *     doctrine_mongodb_odm?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *     },
 *     oauth?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         clientId?: scalar|Param|null, // The oauth client id. // Default: ""
 *         clientSecret?: scalar|Param|null, // The OAuth client secret. Never use this parameter in your production environment. It exposes crucial security information. This feature is intended for dev/test environments only. Enable "oauth.pkce" instead // Default: ""
 *         pkce?: bool|Param, // Enable the oauth PKCE. // Default: false
 *         type?: scalar|Param|null, // The oauth type. // Default: "oauth2"
 *         flow?: scalar|Param|null, // The oauth flow grant type. // Default: "application"
 *         tokenUrl?: scalar|Param|null, // The oauth token url. // Default: ""
 *         authorizationUrl?: scalar|Param|null, // The oauth authentication url. // Default: ""
 *         refreshUrl?: scalar|Param|null, // The oauth refresh url. // Default: ""
 *         scopes?: list<scalar|Param|null>,
 *     },
 *     graphql?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         default_ide?: scalar|Param|null, // Default: "graphiql"
 *         graphiql?: bool|array{
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *         },
 *         introspection?: bool|array{
 *             enabled?: bool|Param, // Resolved at compile time // Default: true
 *         },
 *         max_query_depth?: int|Param, // Default: 20
 *         max_query_complexity?: int|Param, // Default: 500
 *         nesting_separator?: scalar|Param|null, // The separator to use to filter nested fields. // Default: "_"
 *         collection?: array{
 *             pagination?: bool|array{
 *                 enabled?: bool|Param, // Resolved at compile time // Default: true
 *             },
 *         },
 *     },
 *     swagger?: array{
 *         persist_authorization?: bool|Param, // Persist the SwaggerUI Authorization in the localStorage. // Default: false
 *         with_credentials?: bool|Param, // Send credentials (cookies, authorization headers) on Swagger UI cross-origin requests (e.g. when running behind Cloudflare Access). // Default: false
 *         versions?: list<scalar|Param|null>,
 *         api_keys?: array<array{ // Default: []
 *             name?: scalar|Param|null, // The name of the header or query parameter containing the api key.
 *             type?: "query"|"header"|Param, // Whether the api key should be a query parameter or a header.
 *         }>,
 *         http_auth?: array<array{ // Default: []
 *             scheme?: scalar|Param|null, // The OpenAPI HTTP auth scheme, for example "bearer"
 *             bearerFormat?: scalar|Param|null, // The OpenAPI HTTP bearer format
 *         }>,
 *         swagger_ui_extra_configuration?: mixed, // To pass extra configuration to Swagger UI, like docExpansion or filter. // Default: []
 *     },
 *     http_cache?: array{
 *         public?: bool|Param|null, // To make all responses public by default. // Default: null
 *         invalidation?: bool|array{ // Enable the tags-based cache invalidation system.
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             urls?: list<scalar|Param|null>,
 *             scoped_clients?: list<scalar|Param|null>,
 *             max_header_length?: int|Param, // Max header length supported by the cache server. // Default: 7500
 *             request_options?: mixed, // To pass options to the client charged with the request. // Default: []
 *             purger?: scalar|Param|null, // Specify a purger to use (available values: "api_platform.http_cache.purger.varnish.ban", "api_platform.http_cache.purger.varnish.xkey", "api_platform.http_cache.purger.souin"). // Default: "api_platform.http_cache.purger.varnish"
 *         },
 *     },
 *     mercure?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         hub_url?: scalar|Param|null, // The URL sent in the Link HTTP header. If not set, will default to the URL for MercureBundle's default hub. // Default: null
 *         include_type?: bool|Param, // Always include @type in updates (including delete ones). // Default: false
 *     },
 *     messenger?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *     },
 *     elasticsearch?: bool|array{
 *         enabled?: bool|Param, // Default: false
 *         hosts?: list<scalar|Param|null>,
 *         ssl_ca_bundle?: scalar|Param|null, // Path to the SSL CA bundle file for Elasticsearch SSL verification. // Default: null
 *         ssl_verification?: bool|Param, // Enable or disable SSL verification for Elasticsearch connections. // Default: true
 *         client?: "elasticsearch"|"opensearch"|Param, // The search engine client to use: "elasticsearch" or "opensearch". // Default: "elasticsearch"
 *     },
 *     openapi?: array{
 *         contact?: array{
 *             name?: scalar|Param|null, // The identifying name of the contact person/organization. // Default: null
 *             url?: scalar|Param|null, // The URL pointing to the contact information. MUST be in the format of a URL. // Default: null
 *             email?: scalar|Param|null, // The email address of the contact person/organization. MUST be in the format of an email address. // Default: null
 *         },
 *         termsOfService?: scalar|Param|null, // A URL to the Terms of Service for the API. MUST be in the format of a URL. // Default: null
 *         tags?: list<array{ // Default: []
 *             name?: scalar|Param|null,
 *             description?: scalar|Param|null, // Default: null
 *         }>,
 *         license?: array{
 *             name?: scalar|Param|null, // The license name used for the API. // Default: null
 *             url?: scalar|Param|null, // URL to the license used for the API. MUST be in the format of a URL. // Default: null
 *             identifier?: scalar|Param|null, // An SPDX license expression for the API. The identifier field is mutually exclusive of the url field. // Default: null
 *         },
 *         swagger_ui_extra_configuration?: mixed, // To pass extra configuration to Swagger UI, like docExpansion or filter. // Default: []
 *         scalar_extra_configuration?: mixed, // To pass extra configuration to Scalar API Reference, like theme or darkMode. // Default: []
 *         overrideResponses?: bool|Param, // Whether API Platform adds automatic responses to the OpenAPI documentation. // Default: true
 *         error_resource_class?: scalar|Param|null, // The class used to represent errors in the OpenAPI documentation. // Default: null
 *         validation_error_resource_class?: scalar|Param|null, // The class used to represent validation errors in the OpenAPI documentation. // Default: null
 *     },
 *     maker?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         namespace_prefix?: scalar|Param|null, // Add a prefix to all maker generated classes. e.g set it to "Api" to set the maker namespace to "App\Api\" (if the maker.root_namespace config is App). e.g. App\Api\State\MyStateProcessor // Default: ""
 *     },
 *     mcp?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         format?: scalar|Param|null, // The serialization format used for MCP tool input/output. Must be a format registered in api_platform.formats (e.g. "jsonld", "json", "jsonapi"). // Default: "jsonld"
 *     },
 *     exception_to_status?: array<int|Param>,
 *     formats?: array<array{ // Default: {"jsonld":{"mime_types":["application/ld+json"]}}
 *         mime_types?: list<scalar|Param|null>,
 *     }>,
 *     patch_formats?: array<array{ // Default: {"json":{"mime_types":["application/merge-patch+json"]}}
 *         mime_types?: list<scalar|Param|null>,
 *     }>,
 *     docs_formats?: array<array{ // Default: {"jsonld":{"mime_types":["application/ld+json"]},"jsonopenapi":{"mime_types":["application/vnd.openapi+json"]},"html":{"mime_types":["text/html"]},"yamlopenapi":{"mime_types":["application/vnd.openapi+yaml"]}}
 *         mime_types?: list<scalar|Param|null>,
 *     }>,
 *     error_formats?: array<array{ // Default: {"jsonld":{"mime_types":["application/ld+json"]},"jsonproblem":{"mime_types":["application/problem+json"]},"json":{"mime_types":["application/problem+json","application/json"]}}
 *         mime_types?: list<scalar|Param|null>,
 *     }>,
 *     jsonschema_formats?: list<scalar|Param|null>,
 *     defaults?: array{
 *         uri_template?: mixed,
 *         short_name?: mixed,
 *         description?: mixed,
 *         types?: mixed,
 *         operations?: mixed,
 *         formats?: mixed,
 *         input_formats?: mixed,
 *         output_formats?: mixed,
 *         uri_variables?: mixed,
 *         route_prefix?: mixed,
 *         defaults?: mixed,
 *         requirements?: mixed,
 *         options?: mixed,
 *         stateless?: mixed,
 *         sunset?: mixed,
 *         accept_patch?: mixed,
 *         status?: mixed,
 *         host?: mixed,
 *         schemes?: mixed,
 *         condition?: mixed,
 *         controller?: mixed,
 *         class?: mixed,
 *         url_generation_strategy?: mixed,
 *         deprecation_reason?: mixed,
 *         headers?: mixed,
 *         cache_headers?: mixed,
 *         normalization_context?: mixed,
 *         denormalization_context?: mixed,
 *         collect_denormalization_errors?: mixed,
 *         hydra_context?: mixed,
 *         jsonld_context?: mixed,
 *         openapi?: mixed,
 *         validation_context?: mixed,
 *         filters?: mixed,
 *         mercure?: mixed,
 *         messenger?: mixed,
 *         input?: mixed,
 *         output?: mixed,
 *         order?: mixed,
 *         fetch_partial?: mixed,
 *         force_eager?: mixed,
 *         pagination_client_enabled?: mixed,
 *         pagination_client_items_per_page?: mixed,
 *         pagination_client_partial?: mixed,
 *         pagination_via_cursor?: mixed,
 *         pagination_enabled?: mixed,
 *         pagination_fetch_join_collection?: mixed,
 *         pagination_use_output_walkers?: mixed,
 *         pagination_items_per_page?: mixed,
 *         pagination_maximum_items_per_page?: mixed,
 *         pagination_partial?: mixed,
 *         pagination_type?: mixed,
 *         security?: mixed,
 *         security_message?: mixed,
 *         security_post_denormalize?: mixed,
 *         security_post_denormalize_message?: mixed,
 *         security_post_validation?: mixed,
 *         security_post_validation_message?: mixed,
 *         composite_identifier?: mixed,
 *         exception_to_status?: mixed,
 *         query_parameter_validation_enabled?: mixed,
 *         links?: mixed,
 *         graph_ql_operations?: mixed,
 *         provider?: mixed,
 *         processor?: mixed,
 *         state_options?: mixed,
 *         rules?: mixed,
 *         policy?: mixed,
 *         middleware?: mixed,
 *         parameters?: array<array{ // Default: []
 *             class?: scalar|Param|null, // The parameter class for a named global parameter entry.
 *             key?: mixed,
 *             schema?: mixed,
 *             open_api?: mixed,
 *             provider?: mixed,
 *             filter?: mixed,
 *             property?: mixed,
 *             description?: mixed,
 *             properties?: mixed,
 *             required?: mixed,
 *             priority?: mixed,
 *             hydra?: mixed,
 *             constraints?: mixed,
 *             security?: mixed,
 *             security_message?: mixed,
 *             extra_properties?: mixed,
 *             filter_context?: mixed,
 *             native_type?: mixed,
 *             cast_to_array?: mixed,
 *             cast_to_native_type?: mixed,
 *             cast_fn?: mixed,
 *             default?: mixed,
 *             filter_class?: mixed,
 *             operations?: mixed,
 *             ...<string, mixed>
 *         }>,
 *         strict_query_parameter_validation?: mixed,
 *         hide_hydra_operation?: mixed,
 *         json_stream?: mixed,
 *         throw_on_not_found?: mixed,
 *         extra_properties?: mixed,
 *         map?: mixed,
 *         mcp?: mixed,
 *         route_name?: mixed,
 *         errors?: mixed,
 *         read?: mixed,
 *         deserialize?: mixed,
 *         validate?: mixed,
 *         write?: mixed,
 *         serialize?: mixed,
 *         content_negotiation?: mixed,
 *         priority?: mixed,
 *         route_priority?: mixed,
 *         name?: mixed,
 *         allow_create?: mixed,
 *         item_uri_template?: mixed,
 *         ...<string, mixed>
 *     },
 *     ...<string, mixed>
 * }
 * @psalm-type NelmioCorsConfig = array{
 *     defaults?: array{
 *         allow_credentials?: bool|Param, // Default: false
 *         allow_origin?: list<scalar|Param|null>,
 *         allow_headers?: list<scalar|Param|null>,
 *         allow_methods?: list<scalar|Param|null>,
 *         allow_private_network?: bool|Param, // Default: false
 *         expose_headers?: list<scalar|Param|null>,
 *         max_age?: scalar|Param|null, // Default: 0
 *         hosts?: list<scalar|Param|null>,
 *         origin_regex?: bool|Param, // Default: false
 *         forced_allow_origin_value?: scalar|Param|null, // Default: null
 *         skip_same_as_origin?: bool|Param, // Default: true
 *     },
 *     paths?: array<array{ // Default: []
 *         allow_credentials?: bool|Param,
 *         allow_origin?: list<scalar|Param|null>,
 *         allow_headers?: list<scalar|Param|null>,
 *         allow_methods?: list<scalar|Param|null>,
 *         allow_private_network?: bool|Param,
 *         expose_headers?: list<scalar|Param|null>,
 *         max_age?: scalar|Param|null, // Default: 0
 *         hosts?: list<scalar|Param|null>,
 *         origin_regex?: bool|Param,
 *         forced_allow_origin_value?: scalar|Param|null, // Default: null
 *         skip_same_as_origin?: bool|Param,
 *     }>,
 * }
 * @psalm-type WebProfilerConfig = array{
 *     toolbar?: bool|array{ // Profiler toolbar configuration
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         ajax_replace?: bool|Param, // Replace toolbar on AJAX requests // Default: false
 *     },
 *     intercept_redirects?: bool|Param, // Default: false
 *     excluded_ajax_paths?: scalar|Param|null, // Default: "^/((index|app(_[\\w]+)?)\\.php/)?_wdt"
 * }
 * @psalm-type MakerConfig = array{
 *     root_namespace?: scalar|Param|null, // Default: "App"
 *     generate_final_classes?: bool|Param, // Default: true
 *     generate_final_entities?: bool|Param, // Default: false
 * }
 * @psalm-type DoctrineMigrationsConfig = array{
 *     enable_service_migrations?: bool|Param, // Whether to enable fetching migrations from the service container. // Default: false
 *     migrations_paths?: array<scalar|Param|null>,
 *     services?: array<scalar|Param|null>,
 *     factories?: array<scalar|Param|null>,
 *     storage?: array{ // Storage to use for migration status metadata.
 *         table_storage?: array{ // The default metadata storage, implemented as a table in the database.
 *             table_name?: scalar|Param|null, // Default: null
 *             version_column_name?: scalar|Param|null, // Default: null
 *             version_column_length?: scalar|Param|null, // Default: null
 *             executed_at_column_name?: scalar|Param|null, // Default: null
 *             execution_time_column_name?: scalar|Param|null, // Default: null
 *         },
 *     },
 *     migrations?: list<scalar|Param|null>,
 *     connection?: scalar|Param|null, // Connection name to use for the migrations database. // Default: null
 *     em?: scalar|Param|null, // Entity manager name to use for the migrations database (available when doctrine/orm is installed). // Default: null
 *     all_or_nothing?: scalar|Param|null, // Run all migrations in a transaction. // Default: false
 *     check_database_platform?: scalar|Param|null, // Adds an extra check in the generated migrations to allow execution only on the same platform as they were initially generated on. // Default: true
 *     custom_template?: scalar|Param|null, // Custom template path for generated migration classes. // Default: null
 *     organize_migrations?: scalar|Param|null, // Organize migrations mode. Possible values are: "BY_YEAR", "BY_YEAR_AND_MONTH", false // Default: false
 *     enable_profiler?: bool|Param, // Whether or not to enable the profiler collector to calculate and visualize migration status. This adds some queries overhead. // Default: false
 *     transactional?: bool|Param, // Whether or not to wrap migrations in a single transaction. // Default: true
 * }
 * @psalm-type TwigExtraConfig = array{
 *     cache?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *     },
 *     html?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *     },
 *     markdown?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *     },
 *     intl?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *     },
 *     cssinliner?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *     },
 *     inky?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *     },
 *     string?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *     },
 *     commonmark?: array{
 *         renderer?: array{ // Array of options for rendering HTML.
 *             block_separator?: scalar|Param|null,
 *             inner_separator?: scalar|Param|null,
 *             soft_break?: scalar|Param|null,
 *         },
 *         html_input?: "strip"|"allow"|"escape"|Param, // How to handle HTML input.
 *         allow_unsafe_links?: bool|Param, // Remove risky link and image URLs by setting this to false. // Default: true
 *         max_nesting_level?: int|Param, // The maximum nesting level for blocks. // Default: 9223372036854775807
 *         max_delimiters_per_line?: int|Param, // The maximum number of strong/emphasis delimiters per line. // Default: 9223372036854775807
 *         slug_normalizer?: array{ // Array of options for configuring how URL-safe slugs are created.
 *             instance?: mixed,
 *             max_length?: int|Param, // Default: 255
 *             unique?: mixed,
 *         },
 *         commonmark?: array{ // Array of options for configuring the CommonMark core extension.
 *             enable_em?: bool|Param, // Default: true
 *             enable_strong?: bool|Param, // Default: true
 *             use_asterisk?: bool|Param, // Default: true
 *             use_underscore?: bool|Param, // Default: true
 *             unordered_list_markers?: list<scalar|Param|null>,
 *         },
 *         ...<string, mixed>
 *     },
 * }
 * @psalm-type LexikJwtAuthenticationConfig = array{
 *     public_key?: scalar|Param|null, // The key used to sign tokens (useless for HMAC). If not set, the key will be automatically computed from the secret key. // Default: null
 *     additional_public_keys?: list<scalar|Param|null>,
 *     secret_key?: scalar|Param|null, // The key used to sign tokens. It can be a raw secret (for HMAC), a raw RSA/ECDSA key or the path to a file itself being plaintext or PEM. // Default: null
 *     pass_phrase?: scalar|Param|null, // The key passphrase (useless for HMAC) // Default: ""
 *     token_ttl?: scalar|Param|null, // Default: 3600
 *     allow_no_expiration?: bool|Param, // Allow tokens without "exp" claim (i.e. indefinitely valid, no lifetime) to be considered valid. Caution: usage of this should be rare. // Default: false
 *     clock_skew?: scalar|Param|null, // Default: 0
 *     encoder?: array{
 *         service?: scalar|Param|null, // Default: "lexik_jwt_authentication.encoder.lcobucci"
 *         signature_algorithm?: scalar|Param|null, // Default: "RS256"
 *     },
 *     user_id_claim?: scalar|Param|null, // Default: "username"
 *     token_extractors?: array{
 *         authorization_header?: bool|array{
 *             enabled?: bool|Param, // Resolved at compile time // Default: true
 *             prefix?: scalar|Param|null, // Default: "Bearer"
 *             name?: scalar|Param|null, // Default: "Authorization"
 *         },
 *         cookie?: bool|array{
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             name?: scalar|Param|null, // Default: "BEARER"
 *         },
 *         query_parameter?: bool|array{
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             name?: scalar|Param|null, // Default: "bearer"
 *         },
 *         split_cookie?: bool|array{
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             cookies?: list<scalar|Param|null>,
 *         },
 *     },
 *     remove_token_from_body_when_cookies_used?: scalar|Param|null, // Default: true
 *     set_cookies?: array<array{ // Default: []
 *         lifetime?: scalar|Param|null, // The cookie lifetime. If null, the "token_ttl" option value will be used // Default: null
 *         samesite?: "none"|"lax"|"strict"|Param, // Default: "lax"
 *         path?: scalar|Param|null, // Default: "/"
 *         domain?: scalar|Param|null, // Default: null
 *         secure?: scalar|Param|null, // Default: true
 *         httpOnly?: scalar|Param|null, // Default: true
 *         partitioned?: scalar|Param|null, // Default: false
 *         split?: list<scalar|Param|null>,
 *     }>,
 *     api_platform?: bool|array{ // API Platform compatibility: add check_path in OpenAPI documentation.
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         check_path?: scalar|Param|null, // The login check path to add in OpenAPI. // Default: null
 *         username_path?: scalar|Param|null, // The path to the username in the JSON body. // Default: null
 *         password_path?: scalar|Param|null, // The path to the password in the JSON body. // Default: null
 *     },
 *     access_token_issuance?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         signature?: array{
 *             algorithm?: scalar|Param|null, // The algorithm use to sign the access tokens.
 *             key?: scalar|Param|null, // The signature key. It shall be JWK encoded.
 *         },
 *         encryption?: bool|array{
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             key_encryption_algorithm?: scalar|Param|null, // The key encryption algorithm is used to encrypt the token.
 *             content_encryption_algorithm?: scalar|Param|null, // The key encryption algorithm is used to encrypt the token.
 *             key?: scalar|Param|null, // The encryption key. It shall be JWK encoded.
 *         },
 *     },
 *     access_token_verification?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         signature?: array{
 *             header_checkers?: list<scalar|Param|null>,
 *             claim_checkers?: list<scalar|Param|null>,
 *             mandatory_claims?: list<scalar|Param|null>,
 *             allowed_algorithms?: list<scalar|Param|null>,
 *             keyset?: scalar|Param|null, // The signature keyset. It shall be JWKSet encoded.
 *         },
 *         encryption?: bool|array{
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             continue_on_decryption_failure?: bool|Param, // If enable, non-encrypted tokens or tokens that failed during decryption or verification processes are accepted. // Default: false
 *             header_checkers?: list<scalar|Param|null>,
 *             allowed_key_encryption_algorithms?: list<scalar|Param|null>,
 *             allowed_content_encryption_algorithms?: list<scalar|Param|null>,
 *             keyset?: scalar|Param|null, // The encryption keyset. It shall be JWKSet encoded.
 *         },
 *     },
 *     blocklist_token?: bool|array{
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         cache?: scalar|Param|null, // Storage to track blocked tokens // Default: "cache.app"
 *     },
 * }
 * @psalm-type MonologConfig = array{
 *     use_microseconds?: scalar|Param|null, // Default: true
 *     timezone?: string|Param|null, // The timezone used for the timestamp of every log record (e.g. "UTC" or "Europe/Paris"). Defaults to the PHP default timezone. // Default: null
 *     channels?: list<scalar|Param|null>,
 *     handlers?: array<array{ // Default: []
 *         type?: scalar|Param|null,
 *         id?: scalar|Param|null,
 *         enabled?: bool|Param, // Default: true
 *         priority?: scalar|Param|null, // Default: 0
 *         level?: scalar|Param|null, // Default: "DEBUG"
 *         bubble?: bool|Param, // Default: true
 *         interactive_only?: bool|Param, // Default: false
 *         app_name?: scalar|Param|null, // Default: null
 *         include_stacktraces?: bool|Param, // Default: false
 *         base_path?: scalar|Param|null, // Default: null
 *         process_psr_3_messages?: array{
 *             enabled?: bool|Param|null, // Default: null
 *             date_format?: scalar|Param|null,
 *             remove_used_context_fields?: bool|Param,
 *             ...<string, mixed>
 *         },
 *         path?: scalar|Param|null, // Default: "%kernel.logs_dir%/%kernel.environment%.log"
 *         file_permission?: scalar|Param|null, // Default: null
 *         use_locking?: bool|Param, // Default: false
 *         filename_format?: scalar|Param|null, // Default: "{filename}-{date}"
 *         date_format?: scalar|Param|null, // Default: "Y-m-d"
 *         ident?: scalar|Param|null, // Default: "php"
 *         logopts?: scalar|Param|null, // Default: 1
 *         facility?: scalar|Param|null, // Default: "user"
 *         max_files?: scalar|Param|null, // Default: 0
 *         action_level?: scalar|Param|null, // Default: "WARNING"
 *         activation_strategy?: scalar|Param|null, // Default: null
 *         stop_buffering?: bool|Param, // Default: true
 *         passthru_level?: scalar|Param|null, // Default: null
 *         excluded_http_codes?: list<array{ // Default: []
 *             code?: scalar|Param|null,
 *             urls?: list<scalar|Param|null>,
 *         }>,
 *         accepted_levels?: list<scalar|Param|null>,
 *         min_level?: scalar|Param|null, // Default: "DEBUG"
 *         max_level?: scalar|Param|null, // Default: "EMERGENCY"
 *         buffer_size?: scalar|Param|null, // Default: 0
 *         flush_on_overflow?: bool|Param, // Default: false
 *         handler?: scalar|Param|null,
 *         url?: scalar|Param|null,
 *         exchange?: scalar|Param|null,
 *         exchange_name?: scalar|Param|null, // Default: "log"
 *         channel?: scalar|Param|null, // Default: null
 *         bot_name?: scalar|Param|null, // Default: "Monolog"
 *         use_attachment?: scalar|Param|null, // Default: true
 *         use_short_attachment?: scalar|Param|null, // Default: false
 *         include_extra?: scalar|Param|null, // Default: false
 *         icon_emoji?: scalar|Param|null, // Default: null
 *         webhook_url?: scalar|Param|null,
 *         exclude_fields?: list<scalar|Param|null>,
 *         token?: scalar|Param|null,
 *         region?: scalar|Param|null,
 *         source?: scalar|Param|null,
 *         use_ssl?: bool|Param, // Default: true
 *         user?: mixed,
 *         title?: scalar|Param|null, // Default: null
 *         host?: scalar|Param|null, // Default: null
 *         port?: scalar|Param|null, // Default: 514
 *         rfc?: scalar|Param|null, // Default: 1
 *         config?: list<scalar|Param|null>,
 *         members?: list<scalar|Param|null>,
 *         connection_string?: scalar|Param|null,
 *         timeout?: scalar|Param|null,
 *         time?: scalar|Param|null, // Default: 60
 *         deduplication_level?: scalar|Param|null, // Default: 400
 *         store?: scalar|Param|null, // Default: null
 *         connection_timeout?: scalar|Param|null,
 *         persistent?: bool|Param,
 *         message_type?: scalar|Param|null, // Default: 0
 *         expand_newlines?: bool|Param, // Default: false
 *         parse_mode?: scalar|Param|null, // Default: null
 *         disable_webpage_preview?: bool|Param|null, // Default: null
 *         disable_notification?: bool|Param|null, // Default: null
 *         split_long_messages?: bool|Param, // Default: false
 *         delay_between_messages?: bool|Param, // Default: false
 *         topic?: int|Param|null, // Default: null
 *         factor?: int|Param, // Default: 1
 *         tags?: Param|string|list<scalar|Param|null>,
 *         console_formatter_options?: mixed, // Default: []
 *         formatter?: scalar|Param|null,
 *         nested?: bool|Param, // Default: false
 *         publisher?: Param|string|array{
 *             id?: scalar|Param|null,
 *             hostname?: scalar|Param|null,
 *             port?: scalar|Param|null, // Default: 12201
 *             chunk_size?: scalar|Param|null, // Default: 1420
 *             encoder?: "json"|"compressed_json"|Param,
 *         },
 *         mongodb?: Param|string|array{
 *             id?: scalar|Param|null, // ID of a MongoDB\Client service
 *             uri?: scalar|Param|null,
 *             username?: scalar|Param|null,
 *             password?: scalar|Param|null,
 *             database?: scalar|Param|null, // Default: "monolog"
 *             collection?: scalar|Param|null, // Default: "logs"
 *         },
 *         elasticsearch?: Param|string|array{
 *             id?: scalar|Param|null,
 *             hosts?: list<scalar|Param|null>,
 *             host?: scalar|Param|null,
 *             port?: scalar|Param|null, // Default: 9200
 *             transport?: scalar|Param|null, // Default: "Http"
 *             user?: scalar|Param|null, // Default: null
 *             password?: scalar|Param|null, // Default: null
 *         },
 *         index?: scalar|Param|null, // Default: "monolog"
 *         document_type?: scalar|Param|null, // Default: "logs"
 *         ignore_error?: scalar|Param|null, // Default: false
 *         redis?: Param|string|array{
 *             id?: scalar|Param|null,
 *             host?: scalar|Param|null,
 *             password?: scalar|Param|null, // Default: null
 *             port?: scalar|Param|null, // Default: 6379
 *             database?: scalar|Param|null, // Default: 0
 *             key_name?: scalar|Param|null, // Default: "monolog_redis"
 *         },
 *         predis?: Param|string|array{ // Deprecated: The "predis" option is deprecated and ignored, use the "redis" option to configure the Predis client.
 *             id?: scalar|Param|null,
 *             host?: scalar|Param|null,
 *         },
 *         from_email?: scalar|Param|null,
 *         to_email?: Param|string|list<scalar|Param|null>,
 *         subject?: scalar|Param|null,
 *         content_type?: scalar|Param|null, // Default: null
 *         headers?: list<scalar|Param|null>,
 *         parameters?: list<scalar|Param|null>,
 *         mailer?: scalar|Param|null, // Default: null
 *         email_prototype?: Param|string|array{
 *             id?: scalar|Param|null,
 *             method?: scalar|Param|null, // Default: null
 *         },
 *         verbosity_levels?: array{
 *             VERBOSITY_QUIET?: scalar|Param|null, // Default: "ERROR"
 *             VERBOSITY_NORMAL?: scalar|Param|null, // Default: "WARNING"
 *             VERBOSITY_VERBOSE?: scalar|Param|null, // Default: "NOTICE"
 *             VERBOSITY_VERY_VERBOSE?: scalar|Param|null, // Default: "INFO"
 *             VERBOSITY_DEBUG?: scalar|Param|null, // Default: "DEBUG"
 *         },
 *         channels?: Param|string|array{
 *             type?: scalar|Param|null,
 *             elements?: list<scalar|Param|null>,
 *             ...<string, mixed>
 *         },
 *     }>,
 * }
 * @psalm-type CocurSlugifyConfig = array{
 *     lowercase?: bool|Param,
 *     lowercase_after_regexp?: bool|Param,
 *     trim?: bool|Param,
 *     strip_tags?: bool|Param,
 *     separator?: scalar|Param|null,
 *     regexp?: scalar|Param|null,
 *     rulesets?: list<scalar|Param|null>,
 * }
 * @psalm-type SilverbackApiComponentsConfig = array{
 *     website_name?: scalar|Param|null,
 *     table_prefix?: scalar|Param|null, // Default: "_acb_"
 *     metadata_key?: scalar|Param|null, // Default: "_metadata"
 *     emails?: array{
 *         from?: scalar|Param|null, // The sender, bare or `Name <address>`, of every email sent with no From of its own, the application's included. Null sets none. // Default: "%env(default::MAILER_EMAIL)%"
 *         logo?: scalar|Param|null, // The Twig path of the logo at the top of every email the bundle sends. // Default: "@SilverbackApiComponents/assets/images/email_logo.png"
 *         logo_width?: scalar|Param|null, // The width in pixels the logo is shown at, so a 2x image renders sharp. Null shows it at its own width. // Default: null
 *     },
 *     client_address_resolver?: scalar|Param|null, // The id of a service implementing ClientAddressResolverInterface, which gives the visitor address the assistant sign-in and two-factor limits count by. The default is the client IP Symfony trusts, so `framework.trusted_proxies` must be right; behind a CDN whose edge addresses many visitors share, name a service that reads the visitor address the CDN forwards. // Default: "silverback.api_components.security.client_ip_address_resolver"
 *     mercure?: array{
 *         hub_name?: scalar|Param|null, // Default: null
 *         secure_subscriptions?: bool|Param, // When true, subscriber JWT tokens only include topics for resources the current user can access. Requires class-level security expressions (i.e. no "object" variable) on API operations to be evaluated at subscription time. // Default: false
 *         cookie?: array{
 *             samesite?: scalar|Param|null, // Default: "strict"
 *         },
 *     },
 *     realtime?: bool|array{ // The admin real-time channel, POST /_/realtime. Disabled, the endpoint is a 404 and no subscriber cookie grants its topic. Fixed when the container is compiled: `enabled` must be a literal boolean, never an environment variable.
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         ...<string, mixed>
 *     },
 *     mcp?: bool|array{ // Experimental. MCP tools that let an admin's assistant read the site and prepare content as drafts, with that admin's permissions. Needs symfony/mcp-bundle, mcp/sdk, symfony/html-sanitizer, symfony/object-mapper and a PSR-17 implementation. Fixed when the container is compiled: `enabled` must be a literal boolean, never an environment variable.
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *         api_origin?: scalar|Param|null, // The public origin of this API, such as https://www.example.com. Assistants are sent to it, so it never comes from a request. Its host is also allowed by the `cwa` MCP server's DNS rebinding protection, besides any `mcp.servers.cwa.http.allowed_hosts`. // Default: null
 *         front_end_origin?: scalar|Param|null, // The origin of the front end, whose connect page approves an assistant. Null uses `user.email_links.default_origin`. // Default: null
 *         image_hosts?: list<scalar|Param|null>,
 *         sign_in?: bool|array{ // Lets an assistant connect with OAuth, each admin approving their own. Needs league/oauth2-server, symfony/http-client, a firewall for the MCP endpoint and a migration. Once enabled the endpoint accepts nothing else. Sign-in requests are limited per network only, by the address `client_address_resolver` gives.
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             live_changes?: bool|Param, // Lets an admin who can publish allow one of their assistants to publish, schedule, make pages live and change live pages, after entering their password. Never deletes. Off by default; a literal boolean. // Default: false
 *             connect_path?: scalar|Param|null, // The path of the front end page that asks the admin to approve an assistant. // Default: "/_cwa/connect"
 *             built_in_hosts?: list<scalar|Param|null>,
 *             ...<string, mixed>
 *         },
 *         ...<string, mixed>
 *     },
 *     two_factor?: array{
 *         required_roles?: list<scalar|Param|null>,
 *         enforce_required_roles?: bool|Param, // Whether `required_roles` applies. False requires two-factor sign-in of nobody, whatever `required_roles` says; read at run time, so an environment variable can switch it, such as for a demo site. // Default: true
 *         setup_skip_days?: scalar|Param|null, // How many days a user in `required_roles` who has not set up two-factor sign-in may skip setting it up for. 0 allows no skip; null means a skip never ends. The `twoFactorSetupSkipDays` site setting (whole days from 0 to 365, or "never") replaces it. // Default: 30
 *         enforce_setup_deadline?: bool|Param, // Whether skipping setting up two-factor sign-in ends for good. True keeps the date of the first skip while two-factor sign-in stays off, and once that skip ends no further skip is allowed, so the user must set it up; false lets a user skip again whenever a skip ends. Read at run time, so an environment variable can switch it. // Default: false
 *         trusted_device?: bool|array{ // Lets a user skip the second factor on a browser they choose to trust, until the lifetime ends or their password or two-factor settings change.
 *             enabled?: bool|Param, // Resolved at compile time // Default: true
 *             lifetime_days?: int|Param, // Default: 30
 *             required_roles?: bool|Param, // Whether users in `required_roles` may trust a browser too. Off by default. // Default: false
 *         },
 *         passkeys?: array{ // Passkeys as a second factor. Each defaults from `user.email_links.default_origin`; with neither set nor a default origin, passkeys are off.
 *             rp_id?: scalar|Param|null, // The relying party id: the front end's registrable domain, such as example.com. Null uses the host of `user.email_links.default_origin`. // Default: null
 *             allowed_origins?: list<scalar|Param|null>,
 *         },
 *     },
 *     sso?: array{ // Sign-in with Google, Microsoft, GitHub or any OpenID Connect provider for users who already have an account. It never creates one. Needs symfony/http-client.
 *         api_origin?: scalar|Param|null, // The public origin of this API, such as https://www.example.com. The redirect URI registered with each provider is this origin and the callback route, never anything from a request. // Default: null
 *         front_end_origin?: scalar|Param|null, // The origin of the front end a sign-in returns to. Null uses `user.email_links.default_origin`. // Default: null
 *         login_path?: scalar|Param|null, // The front end path of the login page, where a sign-in that needs a second factor or that failed lands. // Default: "/login"
 *         default_redirect_path?: scalar|Param|null, // The front end path a sign-in lands on when it was given no `redirect`, or one that is not a plain internal path. // Default: "/"
 *         google?: bool|array{ // Sign-in with Google. `enabled` is fixed when the container is compiled, so it is a literal boolean; the client id and secret may come from the environment.
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             client_id?: scalar|Param|null, // Default: null
 *             client_secret?: scalar|Param|null, // Default: null
 *             allowed_domains?: list<scalar|Param|null>,
 *             ...<string, mixed>
 *         },
 *         microsoft?: bool|array{ // Sign-in with Microsoft. `enabled` is fixed when the container is compiled, so it is a literal boolean; the client id and secret may come from the environment.
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             client_id?: scalar|Param|null, // Default: null
 *             client_secret?: scalar|Param|null, // Default: null
 *             allowed_domains?: list<scalar|Param|null>,
 *             tenant?: scalar|Param|null, // The Microsoft identity platform tenant: `organizations` (any work or school account), `common`, `consumers`, or one tenant id. Add the `auth_time` optional claim to the app registration: reauthenticating an SSO-only user needs it. // Default: "organizations"
 *             allowed_tenants?: list<scalar|Param|null>,
 *             ...<string, mixed>
 *         },
 *         github?: bool|array{ // Sign-in with GitHub. `enabled` is fixed when the container is compiled, so it is a literal boolean; the client id and secret may come from the environment.
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             client_id?: scalar|Param|null, // Default: null
 *             client_secret?: scalar|Param|null, // Default: null
 *             ...<string, mixed>
 *         },
 *         oidc?: array<bool|array{ // Default: []
 *             enabled?: bool|Param, // Resolved at compile time // Default: true
 *             label?: scalar|Param|null, // The name the sign-in button and the account emails show. // Default: null
 *             issuer?: scalar|Param|null, // The issuer, exactly as the provider's ID tokens state it. The endpoints and signing keys come from `<issuer>/.well-known/openid-configuration`, whose `issuer` must be the same string; it is cached for an hour, and a failed fetch for a minute. // Default: null
 *             client_id?: scalar|Param|null, // Default: null
 *             client_secret?: scalar|Param|null, // Default: null
 *             scopes?: list<scalar|Param|null>,
 *             claims?: array{ // The ID token claims that hold the account's stable subject, its email address and whether that address is verified.
 *                 subject?: scalar|Param|null, // Default: "sub"
 *                 email?: scalar|Param|null, // Default: "email"
 *                 email_verified?: scalar|Param|null, // Default: "email_verified"
 *             },
 *             allowed_domains?: list<scalar|Param|null>,
 *             auto_link?: bool|Param, // Whether a first sign-in may link an account by its email address at all. False leaves linking to the user while signed in. // Default: true
 *             trust_email_without_verified_claim?: bool|Param, // Treat the email address as verified when the ID token has no `email_verified` claim, for a provider whose administrators control every address it issues. An explicit `email_verified: false` is never trusted. // Default: false
 *             ...<string, mixed>
 *         }>,
 *     },
 *     route_security?: list<array{ // Default: []
 *         route?: scalar|Param|null,
 *         security?: scalar|Param|null,
 *     }>,
 *     routable_security?: scalar|Param|null, // The expression granting read access to a page or page data that no live route reaches. Null makes every such page public. Unset, it is the draft permission.
 *     refresh_token?: array{
 *         handler_id?: scalar|Param|null,
 *         options?: array<mixed>,
 *         cookie_name?: scalar|Param|null,
 *         ttl?: int|Param, // Seconds a refresh token and the Mercure subscriber cookie last.
 *         database_user_provider?: scalar|Param|null,
 *     },
 *     publishable?: array{
 *         permission?: scalar|Param|null, // The default of publish_permission. // Default: "is_granted('ROLE_CMS_ADMIN')"
 *         draft_permission?: scalar|Param|null, // The expression granting reading and editing drafts of publishable components, adding a new draft component to a group and creating an empty group. The publish permission also grants it. // Default: "is_granted('ROLE_CMS_EDITOR')"
 *         publish_permission?: scalar|Param|null, // The expression granting publishing and every other CWA content write: anything visitors would see at once. Defaults to permission. // Default: null
 *     },
 *     enabled_components?: array{
 *         form?: bool|Param, // Default: true
 *         collection?: bool|Param, // Default: true
 *     },
 *     user?: array{
 *         class_name?: scalar|Param|null,
 *         password_policy?: array{
 *             min_length?: int|Param, // The fewest characters a new password may have, from 8 to 4096; 15 by default, the NIST SP 800-63B-4 minimum for a password that is the only factor. Only a password being set is checked, so a stored shorter password still signs in. // Default: 15
 *             not_compromised?: bool|Param, // Refuse a new password found in a data breach (Have I Been Pwned). Only the first five characters of its SHA-1 hash leave the server; an unreachable service lets the password through. // Default: true
 *         },
 *         login_throttling?: array{ // Refuse a password sign-in after too many wrong passwords for one user from one network, or from one network for any username, in 15 minutes, counted in the database.
 *             enabled?: bool|Param, // Default: true
 *             user_limit?: int|Param, // Wrong passwords allowed for one user from one network in 15 minutes. // Default: 5
 *             network_limit?: int|Param, // Wrong passwords allowed from one network, for any username, in 15 minutes. Raise it for many users behind one address. // Default: 50
 *         },
 *         email_request_limit?: array{
 *             network_limit?: int|Param, // Password reset and verification email requests allowed from one network in 15 minutes. // Default: 10
 *         },
 *         self_delete?: array{ // Let a signed-in user delete their own account with POST /me/delete, confirmed with their password and second factor.
 *             enabled?: bool|Param, // Default: true
 *         },
 *         idle_timeout?: array{ // Refuse to refresh a session left idle for longer than its limit: the user's own idleTimeoutMinutes, else default_minutes for a user reaching any of roles.
 *             default_minutes?: scalar|Param|null, // Minutes from 5 to 1440, or null for no default limit. // Default: 30
 *             roles?: list<scalar|Param|null>,
 *         },
 *         session_max_age_days?: scalar|Param|null, // End a session this many days after its sign-in, however active it is: from 1 to 365, or null for no limit. // Default: 7
 *         email_verification?: bool|array{
 *             enabled?: bool|Param, // Resolved at compile time // Default: true
 *             email?: array{
 *                 redirect_path_query?: scalar|Param|null, // Default: null
 *                 default_redirect_path?: scalar|Param|null, // Default: null
 *                 subject?: scalar|Param|null, // Default: "Please verify your email"
 *             },
 *             default_value?: bool|Param, // Default: false
 *             verify_on_change?: bool|Param, // Default: false
 *             verify_on_register?: bool|Param, // Default: false
 *             deny_unverified_login?: bool|Param, // Default: false
 *             repeat_ttl_seconds?: int|Param, // Default: 300
 *         },
 *         new_email_confirmation?: array{
 *             email?: array{
 *                 redirect_path_query?: scalar|Param|null, // Default: null
 *                 default_redirect_path?: scalar|Param|null, // Default: null
 *                 subject?: scalar|Param|null, // Default: "Please confirm your new email address"
 *             },
 *             request_timeout_seconds?: int|Param, // Default: 86400
 *             repeat_ttl_seconds?: int|Param, // Default: 300
 *         },
 *         password_reset?: array{
 *             email?: array{
 *                 redirect_path_query?: scalar|Param|null, // Default: null
 *                 default_redirect_path?: scalar|Param|null, // Default: null
 *                 subject?: scalar|Param|null, // Default: "Your password reset request"
 *             },
 *             repeat_ttl_seconds?: int|Param, // Default: 86400
 *             request_timeout_seconds?: int|Param, // Default: 3600
 *         },
 *         email_links?: array{
 *             allowed_origins?: list<scalar|Param|null>,
 *             default_origin?: scalar|Param|null, // Default: null
 *         },
 *         emails?: array{
 *             welcome?: bool|array{
 *                 enabled?: bool|Param, // Resolved at compile time // Default: true
 *                 subject?: scalar|Param|null, // Default: "Welcome to {{ website_name }}"
 *             },
 *             user_enabled?: bool|array{
 *                 enabled?: bool|Param, // Resolved at compile time // Default: true
 *                 subject?: scalar|Param|null, // Default: "Your account has been enabled"
 *                 default_redirect_path?: scalar|Param|null, // Default: "/login"
 *             },
 *             username_changed?: bool|array{
 *                 enabled?: bool|Param, // Resolved at compile time // Default: true
 *                 subject?: scalar|Param|null, // Default: "Your username has been updated"
 *             },
 *             password_changed?: bool|array{
 *                 enabled?: bool|Param, // Resolved at compile time // Default: true
 *                 subject?: scalar|Param|null, // Default: "Your password has been changed"
 *             },
 *             change_email_notice?: bool|array{
 *                 enabled?: bool|Param, // Resolved at compile time // Default: true
 *                 subject?: scalar|Param|null, // Default: "Your email address is being changed"
 *             },
 *             two_factor_reset?: bool|array{
 *                 enabled?: bool|Param, // Resolved at compile time // Default: true
 *                 subject?: scalar|Param|null, // Default: "Two-factor sign-in has been reset"
 *             },
 *             two_factor_blocked?: bool|array{
 *                 enabled?: bool|Param, // Resolved at compile time // Default: true
 *                 subject?: scalar|Param|null, // Default: "Two-factor sign-in has been blocked"
 *             },
 *             sso_linked?: bool|array{
 *                 enabled?: bool|Param, // Resolved at compile time // Default: true
 *                 subject?: scalar|Param|null, // Default: "An account was linked to your sign-in"
 *             },
 *             sso_unlinked?: bool|array{
 *                 enabled?: bool|Param, // Resolved at compile time // Default: true
 *                 subject?: scalar|Param|null, // Default: "An account was removed from your sign-in"
 *             },
 *         },
 *     },
 *     http_cache?: array{ // Cache-safety headers for responses that vary by the authenticated session, and the resource classes whose writes invalidate the front end's rendered HTML.
 *         personalised_resource_classes?: list<scalar|Param|null>,
 *         scheduled_expiry_resource_classes?: list<scalar|Param|null>,
 *         purge_rendered_html_classes?: list<scalar|Param|null>,
 *         warm_after_flush?: bool|array{ // After a successful flush of the whole HTTP cache (the purge endpoint with no body, `purge-http-cache` with no options, a fixture load), dispatch a bounded warm of the public routes, shortest first, once with `Accept-Encoding: gzip` and once with `br`, as `Silverback\ApiComponentsBundle\Message\WarmHttpCacheMessage` messages on `messenger.default_bus`. Route that message to an async transport: without one the warm runs inside the request or command that flushed.
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             base_url?: scalar|Param|null, // The URL of the HTTP cache in front of the API, as `warm-http-cache --base-url`. // Default: "http://localhost"
 *             max_time?: float|Param, // Seconds after which each warm stops starting requests; requests in flight still finish, so a warm can run up to max_time + timeout. // Default: 60.0
 *             concurrency?: int|Param, // The most warm requests in flight at once. // Default: 2
 *             timeout?: float|Param, // The most seconds one warm request may take. // Default: 30.0
 *             limit?: scalar|Param|null, // Warm at most this many routes, shortest paths first; null warms every public route until the maximum time. // Default: null
 *             requests_per_connection?: scalar|Param|null, // Send `Connection: close` on every Nth warm request, as `warm-http-cache --requests-per-connection`, so a Kubernetes Service, which balances per connection, spreads the warm across its pods; 1 opens a new connection for every request; null keeps connections alive. // Default: null
 *         },
 *     },
 *     orphaned_resources?: array{
 *         notify?: array{ // Emails sent by `silverback:api-components:scan-orphaned` when its result differs from the last stored report. No recipients means no emails.
 *             recipients?: mixed, // Email addresses, bare or `Name <address>`: a list, or one comma-separated string so that an environment variable can supply them. Quote a name containing a comma. // Default: []
 *             admin_page_path?: scalar|Param|null, // The front-end path of the admin page listing orphaned resources, linked from the email on the `user.email_links.default_origin`. // Default: "/_cwa/orphaned"
 *             subject?: scalar|Param|null, // Default: "Orphaned resources changed on {{ website_name }}"
 *         },
 *     },
 *     orphaned_files?: array{ // The orphaned files report: stored files under an uploadable field's filesystem and prefix that no uploadable row references.
 *         minimum_age?: int|Param, // Seconds since a file was last modified before it can be reported. An upload is stored before its row is flushed, so a younger file may be one being uploaded now. // Default: 3600
 *         excluded_paths?: list<scalar|Param|null>,
 *     },
 *     imagine?: array{
 *         memory_limit?: scalar|Param|null, // The PHP memory limit an imagine filter is generated under, raised only for the generation and restored after it, in PHP shorthand (e.g. "512M"). A filter whose estimated cost does not fit under it is skipped and logged. A higher memory_limit is kept; null generates under the current limit. // Default: "320M"
 *     },
 *     uploadable?: array{
 *         cache_control?: array{ // The Cache-Control written on stored files, on Google Cloud Storage and S3 adapters only. A field overrides either value with `cacheControl:` or `imagineCacheControl:` on its #[UploadableField], and `false` there writes none. null writes none.
 *             original?: scalar|Param|null, // For an uploaded file. A stored name is never reused, so it can be immutable. // Default: "public, max-age=31536000, immutable"
 *             imagine?: scalar|Param|null, // For an imagine variant, which is rewritten at the same path when its filter is regenerated. // Default: "public, max-age=2592000"
 *         },
 *         image_max_pixels?: scalar|Param|null, // The pixel limit of a #[UploadedImage] constraint that sets no maxPixels, on upload and in the orphaned files report. 30 megapixels fits the default imagine memory_limit. null sets no limit. // Default: 30000000
 *         image_max_size?: scalar|Param|null, // The size limit of a #[UploadedImage] constraint that sets no maxSize, on upload and in the orphaned files report, as Symfony's File maxSize takes it: bytes, or a number with k, M, G, Ki, Mi or Gi, such as "20M". null sets no limit. // Default: null
 *         profiles?: array<array{ // Default: []
 *             max_size?: scalar|Param|null, // The size limit, as Symfony's File maxSize takes it, such as "10M". null sets none. // Default: null
 *             mime_types?: list<scalar|Param|null>,
 *         }>,
 *     },
 *     fixtures?: array{
 *         assets?: bool|array{ // Where generate-fixtures stores uploaded files by content hash and where a scaffold loads them from. Unset, generate-fixtures writes readable copies beside the scaffold.
 *             enabled?: bool|Param, // Resolved at compile time // Default: false
 *             store?: scalar|Param|null, // local (a folder) or flysystem (one of the application's filesystem adapters). // Default: "local"
 *             path?: scalar|Param|null, // The local store's folder. Null is an assets folder beside the scaffold class. // Default: null
 *             adapter?: scalar|Param|null, // The flysystem store's filesystem adapter alias. // Default: null
 *             prefix?: scalar|Param|null, // The flysystem store's folder within the adapter. // Default: ""
 *         },
 *     },
 *     uuid_uri_variables?: array{
 *         accept_any_identifier?: list<scalar|Param|null>,
 *     },
 *     change_history?: bool|array{ // A site-wide history of content changes, readable and restorable by whoever may publish. On by default and needs a migration for its table. `enabled` is fixed when the container is compiled, so it must be a literal boolean.
 *         enabled?: bool|Param, // Resolved at compile time // Default: true
 *         max_age_days?: int|Param, // Days an entry is kept before the purge command removes it, from 1 to 60. // Default: 30
 *         max_entries?: int|Param, // The most entries the purge command keeps, oldest removed first, from 100 to 50000. The latest publish of each component is always kept, so the history can exceed it by one entry per published component. // Default: 10000
 *         ...<string, mixed>
 *     },
 *     audit_log?: array{ // An append-only record of security events, readable by user admins. Needs a migration for its table.
 *         max_age_days?: int|Param, // Days an entry is kept before the purge command removes it, from 1 to 3650. // Default: 365
 *         client_address_max_age_days?: int|Param, // Days an entry keeps its client address before the purge command clears it, from 1 to 3650. // Default: 90
 *         alerts?: array{ // Emails to user admins when a security event in the audit log matches a rule. Each rule sends at most one email per subject in its window.
 *             recipients?: mixed, // Email addresses, bare or `Name <address>`: a list, or one comma-separated string so that an environment variable can supply them. None means every enabled user who reaches ROLE_USER_ADMIN. // Default: null
 *             admin_page_path?: scalar|Param|null, // The front-end path of the security log, linked from the email on the `user.email_links.default_origin`. // Default: "/_cwa/settings#security"
 *             subject?: scalar|Param|null, // Default: "Security alert on {{ website_name }}"
 *             failed_sign_ins?: array{ // Failed sign-ins for one account, or from one network (an IPv6 /64), reaching `threshold` within `window_minutes`.
 *                 enabled?: bool|Param, // Default: true
 *                 window_minutes?: int|Param, // Minutes in each window, from 1 to 1440. // Default: 15
 *                 threshold?: int|Param, // Failures in one window that send the alert. // Default: 10
 *             },
 *             admin_role_granted?: array{ // An account given a role that reaches an admin role it did not reach before, when created or changed.
 *                 enabled?: bool|Param, // Default: true
 *                 window_minutes?: int|Param, // Minutes in each window, from 1 to 1440. // Default: 15
 *             },
 *             two_factor_reset?: array{ // Two-factor sign-in turned off for an account by anyone other than its owner.
 *                 enabled?: bool|Param, // Default: true
 *                 window_minutes?: int|Param, // Minutes in each window, from 1 to 1440. // Default: 15
 *             },
 *             impersonation_started?: array{ // A user starting to act as another account (`switch_user`), once for each user and account in `window_minutes`.
 *                 enabled?: bool|Param, // Default: true
 *                 window_minutes?: int|Param, // Minutes in each window, from 1 to 1440. // Default: 15
 *             },
 *         },
 *     },
 * }
 * @psalm-type LiipImagineConfig = array{
 *     resolvers?: array<array{ // Default: []
 *         web_path?: array{
 *             web_root?: scalar|Param|null, // Default: "%kernel.project_dir%/public"
 *             cache_prefix?: scalar|Param|null, // Default: "media/cache"
 *         },
 *         aws_s3?: array{
 *             bucket?: scalar|Param|null,
 *             cache?: scalar|Param|null, // Default: false
 *             use_psr_cache?: bool|Param, // Default: false
 *             acl?: scalar|Param|null, // Default: "public-read"
 *             cache_prefix?: scalar|Param|null, // Default: ""
 *             client_id?: scalar|Param|null, // Default: null
 *             client_config?: list<mixed>,
 *             get_options?: array<scalar|Param|null>,
 *             put_options?: array<scalar|Param|null>,
 *             proxies?: array<scalar|Param|null>,
 *             ...<string, mixed>
 *         },
 *         flysystem?: array{
 *             filesystem_service?: scalar|Param|null,
 *             cache_prefix?: scalar|Param|null, // Default: ""
 *             root_url?: scalar|Param|null,
 *             visibility?: "public"|"private"|"noPredefinedVisibility"|Param, // Default: "public"
 *         },
 *         format_extension?: array{
 *             resolver?: scalar|Param|null, // Name of the configured resolver to decorate, for example "default".
 *         },
 *     }>,
 *     loaders?: array<array{ // Default: []
 *         stream?: array{
 *             wrapper?: scalar|Param|null,
 *             context?: scalar|Param|null, // Default: null
 *         },
 *         filesystem?: array{
 *             locator?: "filesystem"|"filesystem_insecure"|Param, // Using the "filesystem_insecure" locator is not recommended due to a less secure resolver mechanism, but is provided for those using heavily symlinked projects. // Default: "filesystem"
 *             data_root?: Param|string|list<scalar|Param|null>,
 *             allow_unresolvable_data_roots?: bool|Param, // Default: false
 *             bundle_resources?: array{
 *                 enabled?: bool|Param, // Default: false
 *                 access_control_type?: "blacklist"|"whitelist"|Param, // Sets the access control method applied to bundle names in "access_control_list" into a blacklist or whitelist. // Default: "blacklist"
 *                 access_control_list?: list<scalar|Param|null>,
 *             },
 *         },
 *         flysystem?: array{
 *             filesystem_service?: scalar|Param|null,
 *         },
 *         asset_mapper?: array<mixed>,
 *         chain?: array{
 *             loaders?: list<scalar|Param|null>,
 *         },
 *     }>,
 *     driver?: scalar|Param|null, // Default: "gd"
 *     cache?: scalar|Param|null, // Default: "default"
 *     cache_base_path?: scalar|Param|null, // Default: ""
 *     data_loader?: scalar|Param|null, // Default: "default"
 *     default_image?: scalar|Param|null, // Default: null
 *     default_filter_set_settings?: array{
 *         quality?: scalar|Param|null, // Default: 100
 *         jpeg_quality?: scalar|Param|null, // Default: null
 *         png_compression_level?: scalar|Param|null, // Default: null
 *         png_compression_filter?: scalar|Param|null, // Default: null
 *         format?: scalar|Param|null, // Default: null
 *         animated?: bool|Param, // Default: false
 *         cache?: scalar|Param|null, // Default: null
 *         data_loader?: scalar|Param|null, // Default: null
 *         default_image?: scalar|Param|null, // Default: null
 *         filters?: array<array<mixed>>,
 *         post_processors?: array<array<mixed>>,
 *     },
 *     controller?: array{
 *         filter_action?: scalar|Param|null, // Default: "Liip\\ImagineBundle\\Controller\\ImagineController::filterAction"
 *         filter_runtime_action?: scalar|Param|null, // Default: "Liip\\ImagineBundle\\Controller\\ImagineController::filterRuntimeAction"
 *         redirect_response_code?: int|Param, // Default: 302
 *         debug?: bool|Param|null, // Whether to report images that can not be generated as an error. Defaults to the kernel debug mode. When disabled, the default image is served instead, if one is configured. // Default: null
 *     },
 *     normalize_filter_set_names?: bool|Param|null, // Whether to replace "-" by "_" in filter set names, as Symfony does for configuration keys. Not setting this option to false is deprecated: the normalization will be removed in 3.0. // Default: null
 *     filter_sets?: array<array{ // Default: []
 *         quality?: scalar|Param|null,
 *         jpeg_quality?: scalar|Param|null,
 *         png_compression_level?: scalar|Param|null,
 *         png_compression_filter?: scalar|Param|null,
 *         format?: scalar|Param|null,
 *         animated?: bool|Param,
 *         cache?: scalar|Param|null,
 *         data_loader?: scalar|Param|null,
 *         default_image?: scalar|Param|null,
 *         filters?: array<array<mixed>>,
 *         post_processors?: array<array<mixed>>,
 *     }>,
 *     twig?: array{
 *         mode?: "none"|"lazy"|"legacy"|Param, // Twig mode: none/lazy/legacy (default) // Default: "legacy"
 *         assets_version?: scalar|Param|null, // Default: null
 *     },
 *     enqueue?: bool|Param, // Enables integration with enqueue if set true. Allows resolve image caches in background by sending messages to MQ. // Default: false
 *     messenger?: bool|array{ // Enables integration with symfony/messenger if set true. Warmup image caches in background by sending messages to MQ.
 *         enabled?: bool|Param, // Resolved at compile time // Default: false
 *     },
 *     templating?: bool|Param, // Enables integration with symfony/templating component // Default: true
 *     webp?: array{
 *         generate?: bool|Param, // Default: false
 *         quality?: int|Param, // Default: 100
 *         cache?: scalar|Param|null, // Default: null
 *         data_loader?: scalar|Param|null, // Default: null
 *         post_processors?: array<array<mixed>>,
 *     },
 *     ...<string, mixed>
 * }
 * @psalm-type DebugConfig = array{
 *     max_items?: int|Param, // Max number of displayed items past the first level, -1 means no limit. // Default: 2500
 *     min_depth?: int|Param, // Minimum tree depth to clone all the items, 1 is default. // Default: 1
 *     max_string_length?: int|Param, // Max length of displayed strings, -1 means no limit. // Default: -1
 *     dump_destination?: scalar|Param|null, // A stream URL where dumps should be written to. // Default: null
 *     theme?: "dark"|"light"|Param, // Changes the color of the dump() output when rendered directly on the templating. "dark" (default) or "light". // Default: "dark"
 * }
 * @psalm-type McpConfig = array{
 *     servers?: list<array{ // Default: []
 *         name?: string|Param|null, // Name advertised to clients. Defaults to the configuration key. // Default: null
 *         version?: string|Param, // Default: "0.0.1"
 *         description?: string|Param|null, // Default: null
 *         icons?: list<array{ // Default: []
 *             src?: string|Param,
 *             mime_type?: string|Param|null, // Default: null
 *             sizes?: list<scalar|Param|null>,
 *         }>,
 *         website_url?: string|Param|null, // Default: null
 *         pagination_limit?: int|Param, // Default: 50
 *         instructions?: string|Param|null, // Default: null
 *         transports?: array{
 *             stdio?: bool|Param, // Expose the server over STDIO via the "mcp:server" command. // Default: false
 *             http?: bool|Param, // Expose the server over HTTP via a controller and route. // Default: true
 *         },
 *         http?: array{
 *             path?: string|Param|null, // HTTP endpoint path. Defaults to "/mcp/<name>". // Default: null
 *             allowed_hosts?: mixed, // DNS rebinding protection hosts (without port). Leave unset to keep the SDK default (localhost only), set an array of hostnames to expose a public MCP server, or false to disable the protection entirely. // Default: null
 *             allowed_origins?: list<scalar|Param|null>,
 *         },
 *         protocol_versions?: Param|string|list<"2024-11-05"|"2025-03-26"|"2025-06-18"|"2025-11-25"|"2026-07-28"|Param>,
 *         request_state?: array{ // Signs the state a multi-round-trip answer carries through the client, which has no session to keep progress in. Required for a modern-era server whose handlers return an InputRequiredResult, and for one whose handlers call ClientGateway::elicit() more than once: the second ask has to carry the first answer to the next round.
 *             key?: string|Param|null, // HMAC key, at least 32 bytes. The same value must reach every process that might serve the retry. // Default: null
 *             ttl?: int|Param, // Seconds a minted state stays valid. // Default: 600
 *         },
 *         cache?: array{ // Cache hints the modern-era leg puts on its answers. The spec requires them on server/discover, the list methods and resources/read.
 *             ttl_ms?: int|Param, // Default freshness in milliseconds. 0 refuses caching. // Default: 0
 *             scope?: "private"|"public"|Param, // Default: "private"
 *             methods?: array<array{ // Default: []
 *                 ttl_ms?: int|Param,
 *                 scope?: "private"|"public"|Param, // Default: "private"
 *             }>,
 *         },
 *         subscriptions?: array{ // Delivery for "subscriptions/listen" streams, which replace the HTTP GET stream in 2026-07-28.
 *             bus?: "none"|"memory"|"cache"|Param, // Default: "none"
 *             cache_pool?: string|Param, // PSR-16 service for the "cache" bus. Under PHP-FPM the publisher and the stream are different workers, so "memory" cannot reach them. // Default: "cache.mcp.notifications"
 *             lifetime?: float|Param, // Seconds a stream is held before the server closes it gracefully. 0 means until the client or the runtime ends it. // Default: 30.0
 *         },
 *         session?: array{ // Session storage. Every server needs its own store: session ids are not namespaced by server, so a shared store makes a session minted on one server valid on the others.
 *             store?: "file"|"memory"|"cache"|"framework"|Param, // Default: "file"
 *             directory?: string|Param|null, // Directory for the "file" store. Defaults to "%kernel.cache_dir%/mcp-sessions/<name>". // Default: null
 *             cache_pool?: string|Param, // PSR-16 cache service for the "cache" store. // Default: "cache.mcp.sessions"
 *             prefix?: string|Param|null, // Key prefix for the "cache" and "framework" stores and a "session.lock.factory" lock. Defaults to "mcp-<name>-". // Default: null
 *             ttl?: int|Param, // Default: 3600
 *             lock?: bool|array{ // Serializes the concurrent requests of one session, so none of them overwrites what another saved.
 *                 enabled?: bool|Param, // Resolved at compile time // Default: false
 *                 factory?: string|Param|null, // Service id of a Symfony\Component\Lock\LockFactory, for a store shared across machines. Unset, the "file" store locks with flock() next to its session files. // Default: null
 *                 timeout?: float|Param, // Seconds to wait for a lock held by another request of the same session. // Default: 30.0
 *                 ttl?: float|Param, // Seconds a "factory" lock lives before its store expires it; must exceed the longest handler run. Ignored by the file lock. // Default: 300.0
 *             },
 *         },
 *         registry?: array{ // The elements this server exposes, either as one list covering every kind or as a map narrowing each kind.
 *             tools?: Param|string|list<scalar|Param|null>,
 *             prompts?: Param|string|list<scalar|Param|null>,
 *             resources?: Param|string|list<scalar|Param|null>,
 *             resource_templates?: Param|string|list<scalar|Param|null>,
 *             apps?: Param|string|list<scalar|Param|null>,
 *             ...<string, mixed>
 *         },
 *     }>,
 *     clients?: list<array{ // Default: []
 *         client_info?: array{ // Identity advertised to every remote server of this client during the initialize handshake.
 *             name?: string|Param|null, // Defaults to the configuration key. // Default: null
 *             version?: string|Param, // Default: "0.0.1"
 *             description?: string|Param|null, // Default: null
 *         },
 *         protocol_version?: "2024-11-05"|"2025-03-26"|"2025-06-18"|"2025-11-25"|"2026-07-28"|Param, // MCP protocol version to negotiate. Leave unset to keep the SDK default. // Default: null
 *         capabilities?: array{ // Client capabilities advertised during the handshake. "roots", "sampling" and "elicitation" are derived from the handlers configured below.
 *             roots_list_changed?: bool|Param, // Default: false
 *         },
 *         roots?: string|Param|null, // Service id implementing Mcp\Client\Handler\Request\RootsCallbackInterface. Answers the server's "roots/list" requests. // Default: null
 *         sampling?: string|Param|null, // Service id implementing Mcp\Client\Handler\Request\SamplingCallbackInterface. Enables the "sampling" capability. // Default: null
 *         elicitation?: string|Param|null, // Service id implementing Mcp\Client\Handler\Request\ElicitationCallbackInterface. Enables the "elicitation" capability. // Default: null
 *         forward_server_logs?: bool|Param, // Forward logging notifications received from the remote servers to the "mcp" logger channel. // Default: true
 *         init_timeout?: int|Param, // Default: 30
 *         request_timeout?: int|Param, // Default: 120
 *         max_retries?: int|Param, // Default: 3
 *         servers?: list<array{ // Default: []
 *             transport?: "stdio"|"http"|Param, // How the server is reached: as a child process (stdio) or over a remote HTTP endpoint (http).
 *             command?: list<scalar|Param|null>,
 *             cwd?: string|Param|null, // Working directory of the stdio child process. // Default: null
 *             env?: list<scalar|Param|null>,
 *             inherit_env?: bool|Param, // Merge "env" on top of the current process environment instead of replacing it. // Default: true
 *             max_buffer_size?: int|Param|null, // Maximum bytes buffered while waiting for a newline. Defaults to the SDK value. // Default: null
 *             url?: string|Param|null, // Endpoint URL of the remote MCP server. // Default: null
 *             headers?: list<scalar|Param|null>,
 *             http_client?: string|Param|null, // Service id of a PSR-18 HTTP client. Defaults to "psr18.http_client" when available. // Default: null
 *             max_sse_buffer_bytes?: int|Param|null, // Maximum bytes buffered per SSE event. Defaults to the SDK value. // Default: null
 *             init_timeout?: int|Param|null, // Overrides the client-level value. // Default: null
 *             request_timeout?: int|Param|null, // Overrides the client-level value. // Default: null
 *             max_retries?: int|Param|null, // Overrides the client-level value. // Default: null
 *         }>,
 *     }>,
 * }
 * @psalm-type ConfigType = array{
 *     imports?: ImportsConfig,
 *     parameters?: ParametersConfig,
 *     services?: ServicesConfig,
 *     framework?: FrameworkConfig,
 *     security?: SecurityConfig,
 *     mercure?: MercureConfig,
 *     twig?: TwigConfig,
 *     doctrine?: DoctrineConfig,
 *     api_platform?: ApiPlatformConfig,
 *     nelmio_cors?: NelmioCorsConfig,
 *     doctrine_migrations?: DoctrineMigrationsConfig,
 *     twig_extra?: TwigExtraConfig,
 *     lexik_jwt_authentication?: LexikJwtAuthenticationConfig,
 *     monolog?: MonologConfig,
 *     cocur_slugify?: CocurSlugifyConfig,
 *     silverback_api_components?: SilverbackApiComponentsConfig,
 *     liip_imagine?: LiipImagineConfig,
 *     mcp?: McpConfig,
 *     "when@dev"?: array{
 *         imports?: ImportsConfig,
 *         parameters?: ParametersConfig,
 *         services?: ServicesConfig,
 *         framework?: FrameworkConfig,
 *         security?: SecurityConfig,
 *         mercure?: MercureConfig,
 *         twig?: TwigConfig,
 *         doctrine?: DoctrineConfig,
 *         api_platform?: ApiPlatformConfig,
 *         nelmio_cors?: NelmioCorsConfig,
 *         web_profiler?: WebProfilerConfig,
 *         maker?: MakerConfig,
 *         doctrine_migrations?: DoctrineMigrationsConfig,
 *         twig_extra?: TwigExtraConfig,
 *         lexik_jwt_authentication?: LexikJwtAuthenticationConfig,
 *         monolog?: MonologConfig,
 *         cocur_slugify?: CocurSlugifyConfig,
 *         silverback_api_components?: SilverbackApiComponentsConfig,
 *         liip_imagine?: LiipImagineConfig,
 *         debug?: DebugConfig,
 *         mcp?: McpConfig,
 *     },
 *     "when@prod"?: array{
 *         imports?: ImportsConfig,
 *         parameters?: ParametersConfig,
 *         services?: ServicesConfig,
 *         framework?: FrameworkConfig,
 *         security?: SecurityConfig,
 *         mercure?: MercureConfig,
 *         twig?: TwigConfig,
 *         doctrine?: DoctrineConfig,
 *         api_platform?: ApiPlatformConfig,
 *         nelmio_cors?: NelmioCorsConfig,
 *         doctrine_migrations?: DoctrineMigrationsConfig,
 *         twig_extra?: TwigExtraConfig,
 *         lexik_jwt_authentication?: LexikJwtAuthenticationConfig,
 *         monolog?: MonologConfig,
 *         cocur_slugify?: CocurSlugifyConfig,
 *         silverback_api_components?: SilverbackApiComponentsConfig,
 *         liip_imagine?: LiipImagineConfig,
 *         mcp?: McpConfig,
 *     },
 *     "when@test"?: array{
 *         imports?: ImportsConfig,
 *         parameters?: ParametersConfig,
 *         services?: ServicesConfig,
 *         framework?: FrameworkConfig,
 *         security?: SecurityConfig,
 *         mercure?: MercureConfig,
 *         twig?: TwigConfig,
 *         doctrine?: DoctrineConfig,
 *         api_platform?: ApiPlatformConfig,
 *         nelmio_cors?: NelmioCorsConfig,
 *         web_profiler?: WebProfilerConfig,
 *         doctrine_migrations?: DoctrineMigrationsConfig,
 *         twig_extra?: TwigExtraConfig,
 *         lexik_jwt_authentication?: LexikJwtAuthenticationConfig,
 *         monolog?: MonologConfig,
 *         cocur_slugify?: CocurSlugifyConfig,
 *         silverback_api_components?: SilverbackApiComponentsConfig,
 *         liip_imagine?: LiipImagineConfig,
 *         mcp?: McpConfig,
 *     },
 *     ...<string, ExtensionType|array{ // extra keys must follow the when@%env% pattern or match an extension alias
 *         imports?: ImportsConfig,
 *         parameters?: ParametersConfig,
 *         services?: ServicesConfig,
 *         ...<string, ExtensionType>,
 *     }>
 * }
 */
final class App
{
    /**
     * @param ConfigType $config
     *
     * @psalm-return ConfigType
     */
    public static function config(array $config): array
    {
        /** @var ConfigType $config */
        $config = AppReference::config($config);

        return $config;
    }
}

namespace Symfony\Component\Routing\Loader\Configurator;

/**
 * This class provides array-shapes for configuring the routes of an application.
 *
 * Example:
 *
 *     ```php
 *     // config/routes.php
 *     namespace Symfony\Component\Routing\Loader\Configurator;
 *
 *     return Routes::config([
 *         'controllers' => [
 *             'resource' => 'routing.controllers',
 *         ],
 *     ]);
 *     ```
 *
 * @psalm-type RouteConfig = array{
 *     path: string|array<string,string>,
 *     controller?: string,
 *     methods?: string|list<string>,
 *     requirements?: array<string,string>,
 *     defaults?: array<string,mixed>,
 *     options?: array<string,mixed>,
 *     host?: string|array<string,string>,
 *     schemes?: string|list<string>,
 *     condition?: string,
 *     locale?: string,
 *     format?: string,
 *     utf8?: bool,
 *     stateless?: bool,
 * }
 * @psalm-type ImportConfig = array{
 *     resource: string,
 *     type?: string,
 *     exclude?: string|list<string>,
 *     prefix?: string|array<string,string>,
 *     name_prefix?: string,
 *     trailing_slash_on_root?: bool,
 *     controller?: string,
 *     methods?: string|list<string>,
 *     requirements?: array<string,string>,
 *     defaults?: array<string,mixed>,
 *     options?: array<string,mixed>,
 *     host?: string|array<string,string>,
 *     schemes?: string|list<string>,
 *     condition?: string,
 *     locale?: string,
 *     format?: string,
 *     utf8?: bool,
 *     stateless?: bool,
 * }
 * @psalm-type AliasConfig = array{
 *     alias: string,
 *     deprecated?: array{package:string, version:string, message?:string},
 * }
 * @psalm-type RoutesConfig = array{
 *     "when@dev"?: array<string, RouteConfig|ImportConfig|AliasConfig>,
 *     "when@prod"?: array<string, RouteConfig|ImportConfig|AliasConfig>,
 *     "when@test"?: array<string, RouteConfig|ImportConfig|AliasConfig>,
 *     ...<string, RouteConfig|ImportConfig|AliasConfig>
 * }
 */
final class Routes
{
    /**
     * @param RoutesConfig $config
     *
     * @psalm-return RoutesConfig
     */
    public static function config(array $config): array
    {
        return $config;
    }
}
