import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// Record ids are UUIDv7 and generated on the client (CLAUDE.md rule 3).
String newId() => _uuid.v7();
