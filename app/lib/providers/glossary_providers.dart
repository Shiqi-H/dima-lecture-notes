import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/glossary_term.dart';
import '../models/language.dart';
import 'user_providers.dart';

final savedTermsProvider = StreamProvider<List<GlossaryTerm>>(
  (ref) => ref.watch(userRepositoryProvider)?.watchTerms() ?? Stream.value([]),
);

/// Starter dictionary for the DIMA course.
/// Also sent to Whisper as a hint, so it contains terms it often gets wrong.
final glossaryTermsProvider = Provider<List<GlossaryTerm>>((ref) {
  return const [
    GlossaryTerm(
      id: '1',
      course: 'DIMA',
      original: TermText(
        'Widget',
        'The basic building block of a Flutter user interface.',
      ),
      translations: {
        Language.italian: TermText(
          'Widget',
          "L'elemento base dell'interfaccia utente di Flutter.",
        ),
        Language.chinese: TermText('组件', 'Flutter 用户界面的基本构成单元。'),
      },
    ),
    GlossaryTerm(
      id: '2',
      course: 'DIMA',
      original: TermText(
        'State',
        'Data that can change while the app is running and affects what the '
            'user sees.',
      ),
      translations: {
        Language.italian: TermText(
          'Stato',
          "Dati che possono cambiare mentre l'app è in esecuzione e che "
              "influenzano ciò che l'utente vede.",
        ),
        Language.chinese: TermText('状态', '应用运行时可能变化、并影响界面显示的数据。'),
      },
    ),
    GlossaryTerm(
      id: '3',
      course: 'DIMA',
      original: TermText(
        'Hot reload',
        'Injects updated code into the running app without losing its state.',
      ),
      translations: {
        Language.italian: TermText(
          'Ricaricamento a caldo',
          "Inserisce il codice aggiornato nell'app in esecuzione senza "
              'perderne lo stato.',
        ),
        Language.chinese: TermText('热重载', '把修改后的代码注入正在运行的应用，同时保留当前状态。'),
      },
    ),
    GlossaryTerm(
      id: '4',
      course: 'DIMA',
      original: TermText(
        'Route',
        'A screen or page of the app that the user can navigate to.',
      ),
      translations: {
        Language.italian: TermText(
          'Percorso',
          "Una schermata o pagina dell'app verso cui l'utente può navigare.",
        ),
        Language.chinese: TermText('路由', '用户可以导航到的应用页面。'),
      },
    ),
    GlossaryTerm(
      id: '5',
      course: 'DIMA',
      original: TermText(
        'Isolate',
        'An independent worker with its own memory, used to run heavy code '
            'without blocking the interface.',
      ),
      translations: {
        Language.italian: TermText(
          'Isolate',
          "Un'unità di esecuzione indipendente con memoria propria, usata per "
              "eseguire codice pesante senza bloccare l'interfaccia.",
        ),
        Language.chinese: TermText('隔离区', '拥有独立内存的执行单元，用来运行耗时代码而不阻塞界面。'),
      },
    ),
    GlossaryTerm(
      id: '6',
      course: 'DIMA',
      original: TermText(
        'Asynchronous programming',
        'Starting a slow operation and continuing with other work until its '
            'result is ready.',
      ),
      translations: {
        Language.italian: TermText(
          'Programmazione asincrona',
          "Avviare un'operazione lenta e continuare con altro lavoro finché "
              'il risultato non è pronto.',
        ),
        Language.chinese: TermText('异步编程', '启动耗时操作后继续执行其他工作，等结果就绪再处理。'),
      },
    ),
    GlossaryTerm(
      id: '7',
      course: 'DIMA',
      original: TermText(
        'Breakpoint',
        'The screen width at which the app switches to a different layout.',
      ),
      translations: {
        Language.italian: TermText(
          'Breakpoint (layout)',
          "La larghezza dello schermo a cui l'app passa a un layout diverso.",
        ),
        Language.chinese: TermText('断点（布局）', '应用切换到另一种布局时的屏幕宽度。'),
      },
    ),
    GlossaryTerm(
      id: '8',
      course: 'DIMA',
      original: TermText(
        'Riverpod',
        'A Flutter library to manage state: providers hold data and logic, widgets watch them.',
      ),
      translations: {
        Language.italian: TermText(
          'Riverpod',
          'Una libreria Flutter per gestire lo stato: i provider contengono dati e logica, i widget li osservano.',
        ),
        Language.chinese: TermText(
          'Riverpod',
          'Flutter 的状态管理库：provider 保存数据和逻辑，widget 监听它们。',
        ),
      },
    ),
    GlossaryTerm(
      id: '9',
      course: 'DIMA',
      original: TermText(
        'setState',
        'Tells Flutter that the state of a StatefulWidget changed, so that it is built again.',
      ),
      translations: {
        Language.italian: TermText(
          'setState',
          'Indica a Flutter che lo stato di uno StatefulWidget è cambiato, così viene ricostruito.',
        ),
        Language.chinese: TermText(
          'setState',
          '通知 Flutter 某个 StatefulWidget 的状态变了，让它重新构建。',
        ),
      },
    ),
    GlossaryTerm(
      id: '10',
      course: 'DIMA',
      original: TermText(
        'StatefulWidget',
        'A widget with mutable state that lives in a separate State object.',
      ),
      translations: {
        Language.italian: TermText(
          'StatefulWidget',
          'Un widget con uno stato modificabile, contenuto in un oggetto State separato.',
        ),
        Language.chinese: TermText('有状态组件', '状态可变的组件，状态保存在单独的 State 对象里。'),
      },
    ),
    GlossaryTerm(
      id: '11',
      course: 'DIMA',
      original: TermText(
        'Firestore',
        "Google's cloud NoSQL database, organized in collections and documents.",
      ),
      translations: {
        Language.italian: TermText(
          'Firestore',
          'Il database NoSQL in cloud di Google, organizzato in collezioni e documenti.',
        ),
        Language.chinese: TermText(
          'Firestore',
          'Google 的云端 NoSQL 数据库，按集合和文档组织数据。',
        ),
      },
    ),
    GlossaryTerm(
      id: '12',
      course: 'DIMA',
      original: TermText(
        'Jetpack Compose',
        "Android's toolkit to build the user interface with composable Kotlin functions.",
      ),
      translations: {
        Language.italian: TermText(
          'Jetpack Compose',
          "Il toolkit di Android per costruire l'interfaccia con funzioni Kotlin componibili.",
        ),
        Language.chinese: TermText(
          'Jetpack Compose',
          'Android 的界面工具包，用可组合的 Kotlin 函数描述界面。',
        ),
      },
    ),
    GlossaryTerm(
      id: '13',
      course: 'DIMA',
      original: TermText(
        'Coroutine',
        'In Kotlin, a function that can be suspended and resumed without blocking a thread.',
      ),
      translations: {
        Language.italian: TermText(
          'Coroutine',
          'In Kotlin, una funzione che può essere sospesa e ripresa senza bloccare un thread.',
        ),
        Language.chinese: TermText('协程', 'Kotlin 中可以挂起、之后再恢复的函数，挂起时不阻塞线程。'),
      },
    ),
    GlossaryTerm(
      id: '14',
      course: 'DIMA',
      original: TermText(
        'Recomposition',
        'Running composable functions again when the state they read changes.',
      ),
      translations: {
        Language.italian: TermText(
          'Ricomposizione',
          'Eseguire di nuovo le funzioni composable quando cambia lo stato che leggono.',
        ),
        Language.chinese: TermText('重组', 'composable 函数读取的状态变化时，重新执行这些函数。'),
      },
    ),
    GlossaryTerm(
      id: '15',
      course: 'DIMA',
      original: TermText(
        'React Native',
        'A framework to build mobile apps for iOS and Android with JavaScript and React.',
      ),
      translations: {
        Language.italian: TermText(
          'React Native',
          'Un framework per creare app mobili per iOS e Android con JavaScript e React.',
        ),
        Language.chinese: TermText(
          'React Native',
          '用 JavaScript 和 React 开发 iOS 和 Android 应用的框架。',
        ),
      },
    ),
  ];
});

/// The terms of one course, in alphabetical order.
final courseGlossaryProvider = Provider.family<List<GlossaryTerm>, String>((
  ref,
  course,
) {
  String sortKey(GlossaryTerm t) => t.original.term.toLowerCase();
  final terms = {
    for (final t in [
      ...ref.watch(glossaryTermsProvider),
      ...?ref.watch(savedTermsProvider).value,
    ])
      if (t.course == course) t.original.term.toLowerCase(): t,
  }.values;
  return terms.where((t) => t.course == course).toList()
    ..sort((a, b) => sortKey(a).compareTo(sortKey(b)));
});

final _savedTranslationLanguageProvider = StreamProvider<Language?>(
  (ref) =>
      ref.watch(userRepositoryProvider)?.watchTranslationLanguage() ??
      Stream.value(null),
);

/// The language terms are translated to. Until the user chooses one, it is the
/// language of the phone.
final translationLanguageProvider = Provider<Language>(
  (ref) =>
      ref.watch(_savedTranslationLanguageProvider).value ??
      Language.fromCode(
        WidgetsBinding.instance.platformDispatcher.locale.languageCode,
      ),
);
