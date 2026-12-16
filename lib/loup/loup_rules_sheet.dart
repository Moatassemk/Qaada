import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/fun_motion.dart' show showQaadaDialog;
import 'loup_engine.dart';

/// ورقة «قواعد اللعبة»: ملخّص بسيط للي يربح، ترتيب الليل، وكل ثماني
/// بالدارجة — نفس النصّ اللي يشوفو اللاعب في بطاقة الدور.
Future<void> showLoupRulesSheet(BuildContext context) async {
  await showQaadaDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('قواعد ذيب في الحومة'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _RulesSectionTitle('كيفاش تربحو؟'),
              const _RulesParagraph(
                '• أهل الحومة يربحو كي يخرجو كل الذياب، وإلا الذيب الوحداني '
                'كان موجود يبقى ليه حقّو.\n'
                '• الذياب يربحو كي يولو قدّ أهل الحومة أو أكثر. '
                'الذيب الوحداني يحسب مع أهل الحومة في العدّ.\n'
                '• الذيب الوحداني يربح كان بقى وحدو حيّ، وما يربحش مع الذياب.\n'
                '• العشّاق من فريقين مختلفين يربحو كان ولّاو آخر زوز أحياء.',
              ),
              const _RulesSectionTitle('الليل'),
              const _RulesParagraph(
                '• الحرامي يبدا جار عادي. في الليلة الأولى يشوف كارتين زايدين '
                'وينجم يبدّل دورو بواحد منهم؛ كان الزوز ذياب لازم ياخذ واحد.\n'
                '• الخطّابة تختار زوز عشّاق في الليلة الأولى. كان مات واحد، '
                'الثاني يموت من الحزن.\n'
                '• الغفير يحمي لاعب كل ليلة (ينجم يحمي روحو) وما يحميش نفس '
                'اللاعب ليلتين ورا بعضهم.\n'
                '• الذياب يختارو ضحية. كبير الذياب ينجّم يزيد ضحية ثانية ما '
                'دام حتى ذيب منهم ما ماتش. الفضولية تنجّم تتجسّس خفية على '
                'الذياب، والذياب عندهم محاولة وحدة طول اللعبة يخمّنو شكون '
                'هي؛ كان نجحو تموت، وكان غلطو تضيع المحاولة.\n'
                '• الذيب الوحداني ينجّم يذبح ذيب مرة كل ليلتين، ويبقى '
                'وحدو باش يربح.\n'
                '• الشوّافة تختار لاعب وتعرف دورو. الحكيمة تعرف ضحية الذياب '
                'وتنجّم تستعمل دواء الإنقاذ ودواء القتل (كل واحد مرة، ويمكن '
                'الزوز في نفس الليلة).',
              ),
              const _RulesSectionTitle('النهار والتصويت'),
              const _RulesParagraph(
                '• اتناقشو، اتّهمو، ودافعو. بعدها كل واحد حي يشير بصبعو.\n'
                '• الأكثر أصوات يخرج من الحومة.\n'
                '• تعادل: الكبش يخرج كان موجود وحي؛ وإلا إعادة تصويت بين '
                'المتعادلين، وكان رجع التعادل ما يخرج حد.\n'
                '• الصيّاد كي يموت (بالليل ولا بالتصويت ولا بسمّ ولا من الحزن) '
                'عندو آخر طلقة يقتل فيها لاعب ولا يمرّر.',
              ),
              const SizedBox(height: 8),
              const _RulesSectionTitle('تفاصيل كل دور'),
              for (final role in LoupRole.values) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSunken,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        role.jobTitle.isEmpty
                            ? role.title
                            : '${role.title} — ${role.jobTitle}',
                        style: AppType.bodyStrong.copyWith(
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        role.ability,
                        style: AppType.bodySmall.copyWith(
                          color: AppColors.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('فهمت'),
        ),
      ],
    ),
  );
}

class _RulesSectionTitle extends StatelessWidget {
  const _RulesSectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text(
          text,
          style: AppType.sectionTitle.copyWith(color: AppColors.onSurface),
        ),
      );
}

class _RulesParagraph extends StatelessWidget {
  const _RulesParagraph(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppType.body.copyWith(color: AppColors.onSurface));
}
