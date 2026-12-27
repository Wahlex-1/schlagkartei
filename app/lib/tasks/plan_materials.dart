import 'dart:convert';

import 'package:drift/drift.dart';

import '../data/database.dart';
import 'task.dart';

/// Products and treatment of one plan, as a task keeps them itself since ADR-124.
typedef PlanMaterials = ({List<TaskMaterial> materials, TaskTreatment? treatment});

/// The active spray and fertiliser plans of a server before ADR-124, by plan id: there
/// the products of a task still stand in its plan. Only read, never written.
Stream<Map<String, PlanMaterials>> watchPlanMaterials(AppDatabase db) => db
    .customSelect(
      'SELECT 1',
      readsFrom: {db.localSprayPlans, db.localSprayPlanItems, db.localFertiliserPlans},
    )
    .watch()
    .asyncMap((_) async {
      final spray = await (db.select(
        db.localSprayPlans,
      )..where((p) => p.active.equals(true))).get();
      final items =
          await (db.select(db.localSprayPlanItems)
                ..where((i) => i.active.equals(true))
                ..orderBy([(i) => OrderingTerm.asc(i.position)]))
              .get();
      final fertiliser = await (db.select(
        db.localFertiliserPlans,
      )..where((p) => p.active.equals(true))).get();
      return {
        for (final p in spray)
          p.id: (
            materials: [
              for (final i in items)
                if (i.planId == p.id)
                  TaskMaterial(
                    productId: i.productId,
                    amountPerHa: i.dosePerHa,
                    useIds: [for (final u in jsonDecode(i.useIds) as List<dynamic>) u as String],
                  ),
            ],
            treatment: TaskTreatment.fromJson(jsonDecode(p.data) as Map<String, dynamic>),
          ),
        for (final p in fertiliser)
          p.id: (
            materials: [TaskMaterial(productId: p.productId, amountPerHa: p.amountKgPerHa)],
            treatment: null,
          ),
      };
    });
