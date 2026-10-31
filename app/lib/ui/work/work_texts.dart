import '../../l10n/gen/app_localizations.dart';
import '../../work/work_master.dart';

String workCategoryText(AppLocalizations l10n, WorkCategory c) => switch (c) {
  WorkCategory.manual => l10n.workCategoryManual,
  WorkCategory.machine => l10n.workCategoryMachine,
  WorkCategory.spray => l10n.workCategorySpray,
  WorkCategory.harvest => l10n.workCategoryHarvest,
  WorkCategory.other => l10n.workCategoryOther,
};

String machineKindText(AppLocalizations l10n, MachineKind? k) => switch (k) {
  MachineKind.tractor => l10n.machineKindTractor,
  MachineKind.implement => l10n.machineKindImplement,
  MachineKind.sprayer => l10n.machineKindSprayer,
  MachineKind.harvester => l10n.machineKindHarvester,
  MachineKind.vehicle => l10n.machineKindVehicle,
  MachineKind.other => l10n.machineKindOther,
  null => l10n.machineKindNone,
};
