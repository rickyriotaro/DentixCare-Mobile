import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/profile_service.dart';
import 'services/notification_service.dart';
import 'janji_temu_page.dart';
import 'login_page.dart';
import 'pages/profile_page.dart';
import 'pages/notifications_page.dart';
import 'pages/medical_records_page.dart';
import 'pages/treatment_plans_page.dart';
import 'pages/controls_page.dart';
import 'services/dashboard_service.dart';
import 'pages/appointment_detail_page.dart';
import 'pages/control_detail_page.dart';
import 'pages/treatment_plan_detail_page.dart';

const pinkFanta = Color(0xFFFF3D8D);
const pinkSoft = Color(0xFFFFE6F0);
const greySoft = Color(0xFFF5F5F5);

class DashboardPasienPage extends StatefulWidget {
  const DashboardPasienPage({super.key});

  @override
  State<DashboardPasienPage> createState() => _DashboardPasienPageState();
}

class _DashboardPasienPageState extends State<DashboardPasienPage> {
  int _currentIndex = 0;
  bool _isLoading = true;
  String _userName = '';
  String _userEmail = '';
  List<dynamic> _upcomingSchedules = [];
  int _unreadNotifCount = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Load from SharedPreferences first for quick display
      final prefs = await SharedPreferences.getInstance();
      final cachedName = prefs.getString('nama') ?? '';
      final cachedEmail = prefs.getString('email') ?? '';

      setState(() {
        _userName = cachedName;
        _userEmail = cachedEmail;
      });

      // Then try to load fresh data from API (each independently)
      try {
        final profileData = await ProfileService.getProfile();
        setState(() {
          _userName =
              profileData['name'] ?? profileData['nama_lengkap'] ?? cachedName;
          _userEmail = profileData['email'] ?? cachedEmail;
        });
        await prefs.setString('nama', _userName);
        await prefs.setString('email', _userEmail);
      } catch (_) {}

      try {
        final schedulesData = await DashboardService.getUpcomingSchedules();
        setState(() {
          _upcomingSchedules = schedulesData;
        });
      } catch (_) {
        _upcomingSchedules = [];
      }

      try {
        final notifData = await NotificationService.getNotifications(
          unreadOnly: true,
        );
        setState(() {
          if (notifData is Map) {
            _unreadNotifCount =
                notifData['unread_count'] ??
                (notifData['data'] is List
                    ? (notifData['data'] as List).length
                    : 0);
          } else if (notifData is List) {
            _unreadNotifCount = notifData.length;
          }
        });
      } catch (_) {
        _unreadNotifCount = 0;
      }

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _logout() async {
    try {
      await ProfileService.logout();
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPasienPage()),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Logout gagal: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      /// ================= BOTTOM NAV =================
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: pinkFanta,
        currentIndex: _currentIndex,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white70,
        onTap: (index) async {
          if (index == 0) {
            // Already on Home, do nothing or reload
            setState(() => _currentIndex = 0);
          } else if (index == 1) {
            // Navigate to Notifications
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationsPage()),
            );
            // Reload unread count after returning
            try {
              final notifData = await NotificationService.getNotifications(
                unreadOnly: true,
              );
              setState(() {
                _unreadNotifCount = notifData['unread_count'] ?? 0;
                _currentIndex = 0;
              });
            } catch (e) {
              setState(() => _currentIndex = 0);
            }
          } else if (index == 2) {
            // Navigate to Profile
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfilePage()),
            );
            setState(() => _currentIndex = 0); // Reset to home after return
          }
        },
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_outlined),
                if (_unreadNotifCount > 0)
                  Positioned(
                    right: -6,
                    top: -6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      child: Text(
                        _unreadNotifCount > 9 ? '9+' : '$_unreadNotifCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            label: 'Notifikasi',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profil',
          ),
        ],
      ),

      /// ================= BODY =================
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              children: [
                _headerSection(),
                const SizedBox(height: 24),

                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(color: pinkFanta),
                  )
                else if (_error != null)
                  _errorWidget()
                else ...[
                  _upcomingSection(),
                  const SizedBox(height: 24),
                  _menuSection(),
                ],

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// ================= HEADER =================
  Widget _headerSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: pinkFanta,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HELLO!',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _userName.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      _userEmail,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.8),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _logout,
                icon: const Icon(Icons.logout, color: Colors.white),
                tooltip: 'Logout',
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// ================= UPCOMING APPOINTMENTS =================
  Widget _upcomingSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row with "Lihat Semua"
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Jadwal Terdekat',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const JanjiTemuPage()),
                  );
                },
                child: const Text(
                  'Lihat Semua',
                  style: TextStyle(
                    fontSize: 14,
                    color: pinkFanta,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (_upcomingSchedules.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: greySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.grey),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Belum ada jadwal terdekat',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ],
              ),
            )
          else
            ..._upcomingSchedules
                .map((schedule) => _scheduleCard(schedule))
                .toList(),
        ],
      ),
    );
  }

  Widget _scheduleCard(dynamic schedule) {
    final type = schedule['type'];
    final id = schedule['id'];
    final title = schedule['title'] ?? '-';
    final date = schedule['date'] ?? '-';
    final time = schedule['time'] ?? '-';
    final description = schedule['description'] ?? '-';
    final color = schedule['color'] ?? 'blue';
    final iconName = schedule['icon'] ?? 'calendar_today';

    Color cardColor;
    IconData icon;

    switch (color) {
      case 'blue':
        cardColor = Colors.blue;
        break;
      case 'purple':
        cardColor = Colors.purple;
        break;
      case 'green':
        cardColor = Colors.green;
        break;
      case 'orange':
        cardColor = Colors.orange;
        break;
      default:
        cardColor = pinkFanta;
    }

    switch (iconName) {
      case 'calendar_today':
        icon = Icons.calendar_today;
        break;
      case 'event_note':
        icon = Icons.event_note;
        break;
      case 'medical_services':
        icon = Icons.medical_services;
        break;
      default:
        icon = Icons.notifications;
    }

    return InkWell(
      onTap: () => _navigateToDetail(type, id),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: cardColor.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: cardColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 20, color: cardColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: cardColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$date • $time',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey.shade400,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: TextStyle(
                color: Colors.black.withOpacity(0.6),
                fontSize: 13,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToDetail(String type, int id) {
    Widget? targetPage;

    switch (type) {
      case 'appointment':
        targetPage = AppointmentDetailPage(appointmentId: id);
        break;
      case 'jadwal_kontrol':
        targetPage = ControlDetailPage(controlId: id);
        break;
      case 'rencana_perawatan':
        targetPage = TreatmentPlanDetailPage(planId: id);
        break;
    }

    if (targetPage != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => targetPage!));
    }
  }

  /// ================= ERROR WIDGET =================
  Widget _errorWidget() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(Icons.error_outline, size: 60, color: Colors.red.shade300),
          const SizedBox(height: 16),
          const Text(
            'Gagal memuat data',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            _error ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadData,
            style: ElevatedButton.styleFrom(backgroundColor: pinkFanta),
            child: const Text(
              'Coba Lagi',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  /// ================= MENU GRID =================
  Widget _menuSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Menu Utama',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            children: [
              _menuItem(
                icon: Icons.calendar_month,
                title: 'Janji\nDokter',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const JanjiTemuPage()),
                  );
                },
              ),
              _menuItem(
                icon: Icons.history,
                title: 'Rekam\nMedis',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MedicalRecordsPage(),
                    ),
                  );
                },
              ),
              _menuItem(
                icon: Icons.medical_services,
                title: 'Rencana\nPerawatan',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TreatmentPlansPage(),
                    ),
                  );
                },
              ),
              _menuItem(
                icon: Icons.event_note,
                title: 'Jadwal\nKontrol',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ControlsPage()),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// ================= MENU ITEM =================
  Widget _menuItem({
    required IconData icon,
    required String title,
    VoidCallback? onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pinkFanta.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: pinkFanta),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
