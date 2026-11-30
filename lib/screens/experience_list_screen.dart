import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/screens/experience_detail_screen.dart';
import 'package:myportofolio_mobile/screens/experience_form.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';

class ExperienceListScreen extends StatefulWidget {
  const ExperienceListScreen({super.key});

  @override
  State<ExperienceListScreen> createState() => _ExperienceListScreenState();
}

class _ExperienceListScreenState extends State<ExperienceListScreen> {
  late Future<List<Experience>> _experiencesFuture;

  @override
  void initState() {
    super.initState();

    // Future diinisialisasi di initState.
    _experiencesFuture = context.read<ApiClient>().getExperiences();
  }

  // Mengambil ulang daftar Experience.
  Future<void> _reload() async {
    final future = context.read<ApiClient>().getExperiences();

    setState(() {
      _experiencesFuture = future;
    });

    try {
      await future;
    } catch (_) {
      // Error ditampilkan melalui FutureBuilder.
    }
  }

  // Membuka detail Experience.
  Future<void> _openDetail(Experience experience) async {
    final id = experience.id;

    try {
      final detail = id == null
          ? experience
          : await context.read<ApiClient>().getExperienceDetail(id);

      if (!mounted) return;

      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (context) => ExperienceDetailScreen(experience: detail),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load experience: $error')),
      );
    }
  }

  // Pengguna harus login sebelum membuka form.
  Future<void> _addExperience() async {
    final loggedIn = await ensureLoggedIn(context);

    if (!mounted || !loggedIn) return;

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const ExperienceFormPage()),
    );

    if (!mounted) return;

    // Refresh jika Experience berhasil ditambahkan.
    if (result == true) {
      await _reload();
    }
  }

  // Tampilan ketika request gagal.
  Widget _buildError(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 48),
            const SizedBox(height: 12),
            Text(
              'Failed to load experiences: $error',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _reload,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  // Tampilan ketika belum ada data.
  Widget _buildEmpty() {
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 180),
          Icon(Icons.work_outline, color: Colors.grey, size: 64),
          SizedBox(height: 16),
          Center(child: Text('No experiences found.')),
        ],
      ),
    );
  }

  // Menampilkan seluruh daftar Experience.
  Widget _buildExperienceList(List<Experience> experiences) {
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: experiences.length,
        itemBuilder: (context, index) {
          final experience = experiences[index];

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),

              leading: const CircleAvatar(
                backgroundColor: Colors.deepPurple,
                child: Icon(Icons.work_outline, color: Colors.white),
              ),

              title: Text(
                experience.title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),

              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 6),

                  Text(experience.category),

                  const SizedBox(height: 4),

                  Text(
                    experience.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 8),

                  Text(
                    '${experience.startedAt ?? "-"}'
                    ' - ${experience.endedAt ?? "-"}',
                  ),

                  const SizedBox(height: 6),

                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 18),
                      const SizedBox(width: 4),
                      Text('${experience.starCount}'),
                    ],
                  ),
                ],
              ),

              trailing: const Icon(Icons.chevron_right),

              onTap: () => _openDetail(experience),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Experiences'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),

      body: FutureBuilder<List<Experience>>(
        future: _experiencesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _buildError(snapshot.error);
          }

          final experiences = snapshot.data ?? const <Experience>[];

          if (experiences.isEmpty) {
            return _buildEmpty();
          }

          return _buildExperienceList(experiences);
        },
      ),

      // Tombol menambah Experience.
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addExperience,
        icon: const Icon(Icons.add),
        label: const Text('Add Experience'),
      ),
    );
  }
}
