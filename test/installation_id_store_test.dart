import 'package:find_job_app/core/utils/InstallationIdStore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'concurrent calls share a UUID that is also saved for later use',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = FlutterSecureStorage();
      final store = InstallationIdStore(storage);

      final ids = await Future.wait([store.getOrCreate(), store.getOrCreate()]);
      final uuidV4 = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );

      expect(ids.first, matches(uuidV4));
      expect(ids.last, ids.first);
      expect(await InstallationIdStore(storage).getOrCreate(), ids.first);
    },
  );
}
