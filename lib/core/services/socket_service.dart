import 'package:mobile/core/constants/constants.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

typedef SocketCallback = void Function(dynamic data);

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  late IO.Socket socket;
  bool _initialized = false;
  String? socketId;
  String? token;

  void initSocket({required String token}) {
    if (_initialized) return;
    _initialized = true;
    this.token = token;

    socket = IO.io(
      ApiConstants.socketUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(5)
          .setReconnectionDelay(2000)
          .build(),
    );

    // ✅ Connected
    socket.onConnect((_) {
      socketId = socket.id;
      print('✅ Connected with socket.id: $socketId');

      // Register user
      registerUserOnServer(token);
    });

    // ❌ Disconnected
    socket.onDisconnect((_) => print('❌ Disconnected'));

    // ⚠️ Error
    socket.onConnectError((err) => print('⚠️ Connect error: $err'));
    socket.onError((err) => print('🚨 Socket error: $err'));

    // 🧠 Optional listeners
    socket.on('message-delivered', (data) {
      print('📦 Delivery confirmed: $data');
    });

    socket.on('typing', (data) {
      print('✍️ Typing event: $data');
    });
  }

  // 🔥 Register logged-in user on server
  void registerUserOnServer(String token) {
    if (socket.connected) {
      socket.emit('register', {'token': token, 'socketId': socket.id});
    }
  }

  // 📤 Send chat message
  void sendMessage(Map<String, dynamic> payload) {
    if (socket.connected) {
      socket.emit('send-message', payload);
    }
  }

  // 📥 Listen to event
  void on(String event, SocketCallback callback) {
    socket.on(event, callback);
  }

  // ❌ Stop listening
  void off(String event, [SocketCallback? callback]) {
    if (callback != null) {
      socket.off(event, callback);
    } else {
      socket.off(event);
    }
  }

  // ✍️ Notify server user is typing
  void sendTypingStatus(String toUserId) {
    socket.emit('typing', {'toUserId': toUserId});
  }

  // ✅ Acknowledge delivery
  void acknowledgeDelivery(String messageId) {
    socket.emit('message-delivered', {'messageId': messageId});
  }

  // 🚮 Cleanup
  void dispose() {
    socket.dispose();
    _initialized = false;
    socketId = null;
    token = null;
  }
}
