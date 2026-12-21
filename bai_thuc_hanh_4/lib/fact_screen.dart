import 'package:flutter/material.dart';
import 'api_service.dart';
import 'login_screen.dart';

class FactScreen extends StatefulWidget {
  const FactScreen({super.key});

  @override
  State<FactScreen> createState() => _FactScreenState();
}

class _FactScreenState extends State<FactScreen> {
  late Future<String?> _factFuture;

  @override
  void initState() {
    super.initState();
    _factFuture = getRandomFact();
  }

  void _lamMoi() {
    setState(() {
      _factFuture = getRandomFact();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cat Fact ngẫu nhiên'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Đăng xuất',
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
              );
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Card(
                  child: Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 150),
                    padding: const EdgeInsets.all(20),
                    alignment: Alignment.center,
                    child: FutureBuilder<String?>(
                      future: _factFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 12),
                              Text('Đang tải...'),
                            ],
                          );
                        }

                        if (snapshot.hasError) {
                          return Text(
                            snapshot.error
                                .toString()
                                .replaceFirst('Exception: ', ''),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.red),
                          );
                        }

                        if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                          return Text(
                            snapshot.data!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 17, height: 1.5),
                          );
                        }

                        return const Text('Không có dữ liệu.');
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _lamMoi,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Lấy câu mới'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}