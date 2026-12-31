library;

/**
 * presentation layer
 * 
 */

export 'presentation_layer/ndk.dart';
export 'presentation_layer/ndk_config.dart';
export 'src/version.dart';

export 'package:ndk_core/domain_layer/entities/ndk_request.dart';

export 'domain_layer/entities/request_response.dart';

export 'package:ndk_core/domain_layer/entities/broadcast_pipeline/broadcast_pipeline_entities.dart';
export 'package:ndk_core/domain_layer/entities/broadcast_response.dart';
export 'package:ndk_core/domain_layer/entities/relay_publish_outcome.dart';
export 'package:ndk_core/domain_layer/entities/request_pipeline/cache_lookup_result.dart';
export 'package:ndk_core/domain_layer/entities/request_pipeline/completion_contract.dart';
export 'package:ndk_core/domain_layer/entities/request_pipeline/event_provenance.dart';
export 'package:ndk_core/domain_layer/entities/request_pipeline/execution_plan.dart';
export 'package:ndk_core/domain_layer/entities/request_pipeline/planning.dart';
export 'package:ndk_core/domain_layer/entities/request_pipeline/replan_request.dart';
export 'package:ndk_core/domain_layer/entities/request_pipeline/request_descriptor.dart';
export 'package:ndk_core/domain_layer/entities/request_pipeline/request_trace.dart';
export 'package:ndk_core/domain_layer/usecases/broadcast_pipeline/broadcast_routing_policy.dart';
export 'package:ndk_core/domain_layer/usecases/request_pipeline/routing_policy.dart'
    show RequestRoutingPolicy, SimpleRoutingPolicy;

/**
 * common entities
 * 
 * to access all entities use 
 * import 'package:ndk/entities.dart' as ndk_entities;
 * 
 */
export 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
export 'package:ndk_core/data_layer/models/nip_01_event_model.dart';
export 'package:ndk_core/domain_layer/entities/filter.dart';

export 'domain_layer/entities/nip_51_list.dart';
export 'domain_layer/entities/contact_list.dart';

export 'package:ndk_core/domain_layer/entities/read_write.dart';
export 'package:ndk_core/domain_layer/entities/relay.dart';
export 'package:ndk_core/domain_layer/entities/auth_handler.dart';
export 'package:ndk_core/domain_layer/entities/auth_policy.dart';
export 'package:ndk_core/domain_layer/entities/relay_connection_key.dart';
export 'package:ndk_core/domain_layer/entities/relay_request_outcome.dart';
export 'package:ndk_core/domain_layer/entities/relay_set.dart';

export 'domain_layer/entities/metadata.dart';
export 'domain_layer/entities/event_filter.dart';
export 'domain_layer/entities/software.dart';

export 'domain_layer/usecases/nwc/responses/get_balance_response.dart';
export 'domain_layer/usecases/nwc/responses/get_budget_response.dart';
export 'domain_layer/usecases/nwc/responses/get_info_response.dart';
export 'domain_layer/usecases/nwc/responses/make_invoice_response.dart';
export 'domain_layer/usecases/nwc/responses/pay_invoice_response.dart';
export 'domain_layer/usecases/nwc/responses/pay_response.dart';
export 'domain_layer/usecases/nwc/responses/receive_response.dart';
export 'domain_layer/entities/wallet/bip321.dart';
export 'domain_layer/usecases/nwc/responses/list_transactions_response.dart';
export 'domain_layer/usecases/nwc/responses/lookup_invoice_response.dart';
export 'domain_layer/usecases/nwc/nwc_connection.dart';
export 'domain_layer/usecases/nwc/nostr_wallet_connect_uri.dart';
export 'domain_layer/usecases/nwc/consts/nwc_method.dart';
export 'domain_layer/usecases/nwc/consts/nwc_extension.dart';
export 'domain_layer/usecases/nwc/consts/budget_renewal_period.dart';

export 'package:ndk_blossom/domain_layer/entities/blossom_blobs.dart';
export 'package:ndk_blossom/domain_layer/entities/blossom_strategies.dart';
export 'package:ndk_blossom/domain_layer/entities/blossom_authorization.dart';
export 'package:ndk_blossom/domain_layer/entities/blob_upload_progress.dart';
export 'package:ndk_blossom/domain_layer/entities/file_hash_progress.dart';

export 'domain_layer/entities/cache_eviction.dart';
export 'domain_layer/entities/event_cache_records.dart';
export 'domain_layer/entities/event_delivery_inspection.dart';
export 'domain_layer/entities/hidden_event.dart';
export 'domain_layer/entities/nip_17_conversation.dart';
export 'domain_layer/entities/nip_17_message.dart';
export 'domain_layer/entities/nip_17_file_message.dart';
export '';

export 'package:ndk_core/domain_layer/entities/account.dart';

/**
 *  export classes that need to be injected
 * 
 */

/// signers / verifiers
export 'package:ndk_core/domain_layer/repositories/event_verifier.dart';
export 'package:ndk_core/domain_layer/repositories/event_signer.dart';
export 'package:ndk_core/data_layer/repositories/verifiers/bip340_event_verifier.dart';

export 'data_layer/repositories/verifiers/rust_event_verifier.dart';

export 'package:ndk_core/data_layer/repositories/signers/bip340_event_signer.dart';

export 'shared/helpers/concurrency_limiter_mixin.dart';

export 'package:ndk_core/domain_layer/entities/pending_signer_request.dart';

export 'package:ndk_core/domain_layer/entities/signer_request_cancelled_exception.dart';
export 'package:ndk_core/domain_layer/entities/signer_request_rejected_exception.dart';

/// cache
export 'domain_layer/repositories/cache_manager.dart';

export 'package:ndk_cashu/domain_layer/repositories/stores/cashu_store.dart';

export 'domain_layer/repositories/stores/contact_list_store.dart';
export 'domain_layer/repositories/stores/decrypted_event_payload_store.dart';
export 'domain_layer/repositories/stores/event_delivery_store.dart';
export 'domain_layer/repositories/stores/event_store.dart';
export 'domain_layer/repositories/stores/metadata_store.dart';
export 'domain_layer/repositories/stores/nip05_store.dart';
export 'domain_layer/repositories/stores/relay_set_store.dart';
export 'domain_layer/repositories/stores/user_relay_list_store.dart';
export 'data_layer/repositories/cache_manager/mem_cache_manager.dart';

/**
 * common usecases
 * 
 */

export "domain_layer/usecases/jit_engine/jit_engine.dart";
export "domain_layer/usecases/requests/requests.dart";
export "domain_layer/usecases/follows/follows.dart";
export 'domain_layer/usecases/metadatas/metadatas.dart';
export 'domain_layer/usecases/user_relay_lists/user_relay_lists.dart';
export 'domain_layer/usecases/lists/lists.dart';
export 'domain_layer/usecases/relay_sets/relay_sets.dart';
export 'domain_layer/usecases/broadcast/broadcast.dart';
export 'domain_layer/usecases/broadcast/broadcast_exceptions.dart';
export 'domain_layer/usecases/gossip/broadcast_audience.dart'
    show RecipientResolver;
export 'domain_layer/usecases/gossip/gossip.dart';
export 'domain_layer/usecases/gossip/gossip_strategy.dart'
    show GossipStrategy, DynamicStrategy, PrecomputedStrategy;
export 'domain_layer/usecases/nwc/nwc.dart';
export 'domain_layer/usecases/zaps/zaps.dart';
export 'domain_layer/usecases/zaps/zap_request.dart';
export 'domain_layer/usecases/zaps/zap_receipt.dart';
export 'domain_layer/usecases/zaps/invoice_response.dart';

export 'package:ndk_blossom/domain_layer/usecases/files/files.dart';
export 'package:ndk_blossom/domain_layer/usecases/files/blossom.dart';
export 'package:ndk_blossom/domain_layer/usecases/files/blossom_exceptions.dart';

export 'domain_layer/usecases/accounts/accounts.dart';

export 'package:ndk_blossom/domain_layer/usecases/files/blossom_user_server_list.dart';

export 'domain_layer/usecases/search/search.dart';
export 'domain_layer/usecases/software/software.dart';
export 'domain_layer/usecases/gift_wrap/gift_wrap.dart';
export 'domain_layer/usecases/decrypted_event_payloads/decrypted_event_payloads.dart';
export 'domain_layer/usecases/cache_eviction/cache_eviction_scheduler.dart';
export 'domain_layer/usecases/dms/dms.dart';

export 'package:ndk_cashu/ndk_cashu.dart';

export 'domain_layer/usecases/wallets/wallets.dart';
export 'domain_layer/usecases/bunkers/bunkers.dart';
export 'domain_layer/usecases/bunkers/models/bunker_connection.dart';
export 'domain_layer/entities/nip46_client_metadata.dart';
export 'domain_layer/usecases/bunkers/models/nostr_connect.dart';
export 'domain_layer/usecases/proof_of_work/proof_of_work.dart';

export 'package:ndk_core/shared/nips/nip13/nip13_exceptions.dart';

export 'package:ndk_core/domain_layer/entities/nip_01_utils.dart';

export 'domain_layer/usecases/nip77/nip77.dart'
    show
        Nip77,
        Nip77Response,
        Nip77NotSupportedException,
        Nip77TimeoutException,
        Nip77AuthUnavailableException,
        Nip77AuthRequiredException;

export 'package:ndk_core/domain_layer/entities/nip77_state.dart'
    show Nip77Result;

export 'domain_layer/usecases/ta/trusted_assertions.dart';
export 'domain_layer/entities/nip_85.dart';

/**
 * other stuff
 * 
 */

export 'package:ndk_core/shared/logger/logger.dart';
export 'package:ndk_core/shared/logger/log_event.dart';
export 'package:ndk_core/shared/logger/log_level.dart';
export 'package:ndk_core/shared/logger/log_output.dart';
export 'package:ndk_core/shared/logger/ndk_logger.dart';
export 'package:ndk_core/shared/logger/console_output.dart';

/**
 * event filters
 * 
 */

export 'shared/event_filters/tag_count_event_filter.dart';

/**
 * Nip 19
 * 
 */

export 'package:ndk_core/shared/nips/nip19/nip19.dart';

/**
 * Nip 49
 *
 */

export 'shared/nips/nip49/nip49.dart';
