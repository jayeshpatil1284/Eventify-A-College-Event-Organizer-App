import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({Key? key}) : super(key: key);

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<Map<String, dynamic>> _notifications = [];

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('notifications') ?? [];

    setState(() {
      _notifications = saved
          .map((item) => json.decode(item) as Map<String, dynamic>)
          .toList();
    });
  }

  Future<void> _clearNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('notifications');
    setState(() {
      _notifications.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Notifications"),
        titleSpacing: 0,
        backgroundColor: const Color(0xff5a7ccf),
        actions: [
          if (_notifications.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_all),
              tooltip: "Clear Notifications",
              onPressed: _clearNotifications,
            ),
        ],
      ),
      body: _notifications.isEmpty
          ? const Center(child: Text(
        "No notifications yet.",
        style: TextStyle(fontSize: 20), // change 18 to your desired size
      ),)
          : ListView.builder(
        itemCount: _notifications.length,
        itemBuilder: (context, index) {
          final notification = _notifications[index];
          //final timestamp = notification['timestamp'] ?? '';
          //final formattedTime = timestamp.toString().substring(0, 16); // yyyy-MM-ddTHH:mm

          return Card(
            color: const Color(0xfff49898),
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ListTile(
              leading: const Icon(Icons.notifications, color: Colors.black),
              title: Text(notification['title'] ?? 'No Title'),
              subtitle: Text(
              notification['body'] ?? 'No Body',
              style: const TextStyle(color: Colors.black),
              ),
            ),
          );
        },
      ),
    );
  }
}
