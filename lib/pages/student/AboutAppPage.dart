import 'package:flutter/material.dart';

class TeamMember {
  final String name;
  final String seatNo;
  final String role;
  final String photoAssetPath;

  TeamMember({
    required this.name,
    required this.seatNo,
    required this.role,
    required this.photoAssetPath,
  });
}

class AboutAppPage extends StatelessWidget {
  AboutAppPage({super.key});

  final List<TeamMember> teamMembers = [
    TeamMember(
      name: 'Jayesh Jitendra Patil',
      seatNo: 'B400530356',
      role: 'Developer and UI',
      photoAssetPath: 'assets/images/jayesh.jpg',
    ),
    TeamMember(
      name: 'Kaushal Girish Nemade',
      seatNo: 'B400530401',
      role: 'Developer',
      photoAssetPath: 'assets/images/kaushal.jpg',
    ),
    TeamMember(
      name: 'Swamini Suresh Hulawale',
      seatNo: 'B400530347',
      role: 'Documentation',
      photoAssetPath: 'assets/images/swamini.jpg',
    ),
    TeamMember(
      name: 'Soham Vikas Padale',
      seatNo: 'B400530408',
      role: 'Documentation',
      photoAssetPath: 'assets/images/soham.jpg',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('About App & Team'),
        titleSpacing: 0,
        backgroundColor: const Color(0xff5a7ccf),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Eventify',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Version 1.0.0',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Text(
              'This Flutter and Firebase-based app streamlines event management at the institute by enabling students to view, register, and receive reminders for upcoming events. Faculty members can create events and track student attendance using QR code-based event passes. Admins have full control to manage both students and faculty, ensuring smooth coordination and oversight of all event-related activities.',
              textAlign: TextAlign.justify,
              style: TextStyle(
                fontSize: 16,
                height: 1.5, // line spacing helps reduce stretching
                letterSpacing: 0.2, // optional fine-tuning
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Meet the Team',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: teamMembers.length,
                itemBuilder: (context, index) {
                  final member = teamMembers[index];
                  return Card(
                    elevation: 3,
                    margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Image part
                          Container(
                            width: 150,
                            height: 200,   // You can adjust height as you want
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              image: DecorationImage(
                                image: AssetImage(member.photoAssetPath),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),

                          const SizedBox(width: 16), // spacing between image and details

                          // Detail part
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  member.name,
                                  style: const TextStyle(
                                      fontSize: 20, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                Text('Seat No: ${member.seatNo}',
                                    style: const TextStyle(fontSize: 16)),
                                const SizedBox(height: 4),
                                Text('Role: ${member.role}',
                                    style: const TextStyle(fontSize: 16)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            Center(
              child: Text(
                '© 2025 ZCOER, Narhe, Pune.',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
