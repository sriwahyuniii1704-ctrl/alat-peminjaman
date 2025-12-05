import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_page.dart';
import 'models/alat_ruangan.dart';
import 'models/peminjam.dart';
import 'widgets/crud_alat_dialog.dart';
import 'widgets/crud_peminjam_dialog.dart';
import 'widgets/filter_peminjam.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({Key? key}) : super(key: key);

  @override
  _AdminPageState createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  int _selectedIndex = 0;
  List<AlatRuangan> _alatRuanganList = [];
  List<Peminjam> _peminjamList = [];
  List<Peminjam> _filteredPeminjamList = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String? _statusFilter;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await Future.wait([_loadAlatRuangan(), _loadPeminjam()]);
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _loadAlatRuangan() async {
    try {
      final response = await http.get(
        Uri.parse('http://localhost:5000/api/alat-ruangan'),
      );
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        setState(() {
          _alatRuanganList = (data['data'] as List)
              .map((item) => AlatRuangan.fromJson(item))
              .toList();
        });
      }
    } catch (e) {
      print('Error loading alat ruangan: $e');
    }
  }

  Future<void> _loadPeminjam() async {
    try {
      String url = 'http://localhost:5000/api/peminjam';
      if (_searchQuery.isNotEmpty) {
        url += '?search=$_searchQuery';
      }

      print('Fetching peminjam dari: $url');
      final response = await http.get(Uri.parse(url));
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        final allPeminjam = (data['data'] as List)
            .map((item) => Peminjam.fromJson(item))
            .toList();

        print('Jumlah peminjam dari API: ${allPeminjam.length}');

        setState(() {
          _peminjamList = allPeminjam;
          _applyFilters();
        });
      } else {
        print('API returned success=false');
      }
    } catch (e) {
      print('Error loading peminjam: $e');
    }
  }

  void _applyFilters() {
    print('Applying filters: search="$_searchQuery", status="$_statusFilter"');

    List<Peminjam> filtered = _peminjamList;

    if (_statusFilter != null) {
      filtered = filtered.where((p) => p.status == _statusFilter).toList();
    }

    print('Jumlah peminjam setelah filter: ${filtered.length}');

    setState(() {
      _filteredPeminjamList = filtered;
    });
  }

  Future<void> _showAlatRuanganDialog({AlatRuangan? item}) async {
    await showDialog(
      context: context,
      builder: (context) => CrudAlatDialog(
        alatRuangan: item,
        onSuccess: () {
          _loadAlatRuangan();
        },
      ),
    );
  }

  Future<void> _showPeminjamDialog({Peminjam? item}) async {
    await showDialog(
      context: context,
      builder: (context) => CrudPeminjamDialog(
        peminjam: item,
        alatRuanganList: _alatRuanganList,
        onSuccess: () {
          _loadPeminjam();
        },
      ),
    );
  }

  Future<void> _deleteAlatRuangan(int id) async {
    final confirmed = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi'),
        content: const Text('Apakah Anda yakin ingin menghapus data ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('BATAL'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('HAPUS'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final response = await http.delete(
          Uri.parse('http://localhost:5000/api/alat-ruangan/$id'),
        );
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Data berhasil dihapus')),
          );
          _loadAlatRuangan();
        }
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _deletePeminjam(int id) async {
    final confirmed = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi'),
        content: const Text(
          'Apakah Anda yakin ingin menghapus data peminjam ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('BATAL'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('HAPUS'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final response = await http.delete(
          Uri.parse('http://localhost:5000/api/peminjam/$id'),
        );
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Peminjam berhasil dihapus')),
          );
          _loadPeminjam();
        }
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }

  Widget _buildAlatRuanganTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Data Alat/Ruangan',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                onPressed: () => _showAlatRuanganDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Data'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: _alatRuanganList.length,
            itemBuilder: (context, index) {
              final item = _alatRuanganList[index];
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                child: ListTile(
                  leading: item.fotoPath != null
                      ? CircleAvatar(
                          backgroundImage: NetworkImage(
                            'http://localhost:5000/uploads/${item.fotoPath}',
                          ),
                        )
                      : const CircleAvatar(child: Icon(Icons.category)),
                  title: Text(item.nama),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Jenis: ${item.jenis.toUpperCase()}'),
                      Text(
                        'Status: ${item.status?.toUpperCase() ?? 'Tersedia'}',
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _showAlatRuanganDialog(item: item),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteAlatRuangan(item.id!),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPeminjamTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Data Peminjam',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                onPressed: () => _showPeminjamDialog(),
                icon: const Icon(Icons.person_add),
                label: const Text('Tambah Peminjam'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: FilterPeminjam(
            onSearchChanged: (query) {
              setState(() {
                _searchQuery = query;
              });
              _loadPeminjam();
            },
            onStatusFilterChanged: (status) {
              setState(() {
                _statusFilter = status;
              });
              _applyFilters();
            },
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: _filteredPeminjamList.length,
            itemBuilder: (context, index) {
              final item = _filteredPeminjamList[index];
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                child: ListTile(
                  leading: item.fotoKtpPath != null
                      ? CircleAvatar(
                          backgroundImage: NetworkImage(
                            'http://localhost:5000/uploads/${item.fotoKtpPath}',
                          ),
                        )
                      : const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(item.nama),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Domisili: ${item.domisili}'),
                      Text(
                        'Alat/Ruangan: ${item.alatRuanganNama ?? 'Tidak ada'}',
                      ),
                      Text(
                        'Booking: ${item.tanggalBooking.day}/${item.tanggalBooking.month}/${item.tanggalBooking.year}',
                      ),
                      Text(
                        'Checkout: ${item.tanggalCheckout.day}/${item.tanggalCheckout.month}/${item.tanggalCheckout.year}',
                      ),
                      Chip(
                        label: Text(
                          item.status?.toUpperCase() ?? 'AKTIF',
                          style: const TextStyle(fontSize: 10),
                        ),
                        backgroundColor: item.status == 'aktif'
                            ? Colors.green[100]
                            : item.status == 'selesai'
                            ? Colors.blue[100]
                            : Colors.red[100],
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _showPeminjamDialog(item: item),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deletePeminjam(item.id!),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: _selectedIndex == 0 ? _buildAlatRuanganTab() : _buildPeminjamTab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.category),
            label: 'Alat/Ruangan',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Peminjam'),
        ],
      ),
    );
  }
}
