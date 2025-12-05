import 'package:flutter/material.dart';

class FilterPeminjam extends StatefulWidget {
  final Function(String) onSearchChanged;
  final Function(String?) onStatusFilterChanged;

  const FilterPeminjam({
    Key? key,
    required this.onSearchChanged,
    required this.onStatusFilterChanged,
  }) : super(key: key);

  @override
  _FilterPeminjamState createState() => _FilterPeminjamState();
}

class _FilterPeminjamState extends State<FilterPeminjam> {
  final TextEditingController _searchController = TextEditingController();
  String? _selectedStatus;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    widget.onSearchChanged(_searchController.text);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            labelText: 'Cari berdasarkan nama',
            prefixIcon: const Icon(Icons.search),
            border: const OutlineInputBorder(),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                    },
                  )
                : null,
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _selectedStatus,
          decoration: const InputDecoration(
            labelText: 'Filter Status',
            border: OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem(value: null, child: Text('Semua Status')),
            ...['aktif', 'selesai', 'batal'].map(
              (status) => DropdownMenuItem(
                value: status,
                child: Text(status.toUpperCase()),
              ),
            ),
          ],
          onChanged: (value) {
            setState(() {
              _selectedStatus = value;
            });
            widget.onStatusFilterChanged(value);
          },
        ),
      ],
    );
  }
}
