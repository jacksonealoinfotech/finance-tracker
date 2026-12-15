import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';
import 'package:finanace_tracker/features/debts/domain/repositories/debt_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

@injectable
class DebtsCubit extends LoadCubit<List<Debt>> {
  DebtsCubit(this._debts) : super(_debts.changes);

  final DebtRepository _debts;

  @override
  Future<Result<List<Debt>>> fetch() => _debts.getDebts();
}
