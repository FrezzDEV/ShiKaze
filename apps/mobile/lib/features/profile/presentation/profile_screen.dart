import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers/app_providers.dart';
import '../../../core/storage/chapter_storage_service.dart';
import '../../../core/ui/shikaze_components.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Future<ChapterStorageLocation>? _storageFuture;
  bool _changingStorage = false;

  @override
  void initState() {
    super.initState();
    _loadStorageLocation();
  }

  void _loadStorageLocation() {
    _storageFuture = ref.read(chapterStorageProvider).getLocation();
  }

  Future<void> _chooseStorageDirectory() async {
    setState(() => _changingStorage = true);
    try {
      final selected =
          await ref.read(chapterStorageProvider).chooseDirectory();
      if (!mounted) return;
      if (selected) {
        setState(_loadStorageLocation);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Папка загрузок изменена')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось выбрать папку. Попробуй ещё раз.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _changingStorage = false);
    }
  }

  Future<void> _restoreDefaultStorage() async {
    setState(() => _changingStorage = true);
    try {
      await ref.read(chapterStorageProvider).useDefaultDirectory();
      if (!mounted) return;
      setState(_loadStorageLocation);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выбрано стандартное хранилище ShiKaze')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось изменить папку загрузок.')),
      );
    } finally {
      if (mounted) setState(() => _changingStorage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: BottomBar(
        index: 3,
        onChanged: (i) {
          const routes = ['/', '/library', '/history', '/profile'];
          context.go(routes[i]);
        },
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(22, 18, 22, 0),
                child: Text(
                  'Профиль',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.7,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(22),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE9E6DF)),
                  ),
                  child: const Row(
                    children: [
                      CircleAvatar(
                        radius: 25,
                        backgroundColor: Color(0xFFEDE9E1),
                        child: Icon(
                          Icons.person_outline_rounded,
                          color: Color(0xFF4D4A45),
                        ),
                      ),
                      SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Гость',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Настрой приложение под себя',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF77736B),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: _buildStorageCard(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStorageCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE9E6DF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.download_for_offline_outlined, size: 21),
              SizedBox(width: 9),
              Text(
                'Загрузки',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Папка, в которой будут храниться скачанные главы.',
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: Color(0xFF77736B),
            ),
          ),
          const SizedBox(height: 12),
          FutureBuilder<ChapterStorageLocation>(
            future: _storageFuture,
            builder: (context, snapshot) {
              final location = snapshot.data;
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F5F2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.folder_outlined, size: 18),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            location?.isCustom == true
                                ? 'Пользовательская папка'
                                : 'Папка приложения',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            snapshot.connectionState != ConnectionState.done
                                ? 'Определяем расположение…'
                                : location?.displayPath ?? 'Путь недоступен',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF77736B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                      _changingStorage ? null : _chooseStorageDirectory,
                  icon: const Icon(Icons.folder_open_outlined, size: 17),
                  label: const Text('Выбрать папку'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Использовать папку приложения',
                onPressed: _changingStorage ? null : _restoreDefaultStorage,
                icon: const Icon(Icons.restart_alt_rounded),
              ),
            ],
          ),
          if (_changingStorage) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(minHeight: 2),
          ],
        ],
      ),
    );
  }
}
