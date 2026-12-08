// ignore_for_file: constant_identifier_names

/// Default timeout in seconds for the WebSocket connection.
/// max time to wait for the connection to be established
const int DEFAULT_WEB_SOCKET_CONNECT_TIMEOUT = 4;

/// Connect timeout in seconds for a broadcast to specific relays.
/// Chrome holds a new WebSocket back up to 5 s while others pend or fail.
const int BROADCAST_SPECIFIC_CONNECT_TIMEOUT = 8;

/// Default timeout in seconds for retrying the WebSocket connection.
const int FAIL_RELAY_CONNECT_TRY_AFTER_SECONDS = 60;
