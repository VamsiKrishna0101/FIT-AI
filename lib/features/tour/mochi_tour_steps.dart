/// Mochi's first-visit tour: what Mochi says on each tab, box by box.
///
/// A step with a [MochiTourStep.target] lights up the box marked with the
/// same id by a `MochiTourTarget`; a step without one is Mochi talking in the
/// middle of the screen (the hello and the goodbye). Boxes that are not on
/// the screen right now (no plan yet, still loading) are skipped.
library;

enum MochiTourTab { today, train, body, progress }

class MochiTourStep {
  final String? target;
  final String text;
  const MochiTourStep(this.text, {this.target});
}

/// One stop of a running tour: the tab that must be showing, and the step.
class MochiTourItem {
  final MochiTourTab tab;
  final MochiTourStep step;
  const MochiTourItem(this.tab, this.step);
}

abstract final class MochiTourIds {
  /// A tab's button in the bottom bar.
  static String nav(MochiTourTab tab) => 'nav.${tab.name}';
  static bool isNav(String id) => id.startsWith('nav.');

  static const todayWeek = 'today.week';
  static const todayRecovery = 'today.recovery';
  static const todaySession = 'today.session';
  static const todayNutrition = 'today.nutrition';
  static const todayWater = 'today.water';
  static const todayStats = 'today.stats';

  static const trainLibrary = 'train.library';
  static const trainWeek = 'train.week';
  static const trainSession = 'train.session';
  static const trainExercises = 'train.exercises';
  static const trainWeeklyPlan = 'train.weeklyPlan';
  static const trainMyWorkouts = 'train.myWorkouts';

  static const bodyMode = 'body.mode';
  static const bodyCalendar = 'body.calendar';
  static const bodyMap = 'body.map';
  static const bodySide = 'body.side';
  static const bodyMeasurements = 'body.measurements';

  static const progressRange = 'progress.range';
  static const progressPhotos = 'progress.photos';
  static const progressActivity = 'progress.activity';
  static const progressMuscles = 'progress.muscles';
  static const progressExercises = 'progress.exercises';
  static const progressBody = 'progress.body';
}

const mochiTourSteps = <MochiTourTab, List<MochiTourStep>>{
  MochiTourTab.today: [
    MochiTourStep("Hi, I'm Mochi, your coach. Let me show you around"),
    MochiTourStep('This is your week. Every day you train fills in here',
        target: MochiTourIds.todayWeek),
    MochiTourStep(
        'This is how ready your body is today. High means push hard, low means take it easy',
        target: MochiTourIds.todayRecovery),
    MochiTourStep("This is today's workout. Tap it when you're ready to lift",
        target: MochiTourIds.todaySession),
    MochiTourStep("Your food for today. Hit your protein and I'm happy",
        target: MochiTourIds.todayNutrition),
    MochiTourStep('Tap here every time you drink a glass of water',
        target: MochiTourIds.todayWater),
    MochiTourStep(
        'Update your weight and body info here so your plan keeps fitting you',
        target: MochiTourIds.todayStats),
    MochiTourStep("That's your day! Let's get to work"),
  ],
  MochiTourTab.train: [
    MochiTourStep('This is where you train. Quick tour!'),
    MochiTourStep(
        'Every exercise lives here, with how-to guides. Look up any move',
        target: MochiTourIds.trainLibrary),
    MochiTourStep("Tap a day to see or plan that day's workout",
        target: MochiTourIds.trainWeek),
    MochiTourStep(
        "Today's workout. Hit start and I'll track every set with you",
        target: MochiTourIds.trainSession),
    MochiTourStep("These are today's moves. Tap Edit to swap or add exercises",
        target: MochiTourIds.trainExercises),
    MochiTourStep("Your full week's plan. I built it from your goals",
        target: MochiTourIds.trainWeeklyPlan),
    MochiTourStep('Save your own workouts here and reuse them anytime',
        target: MochiTourIds.trainMyWorkouts),
    MochiTourStep("Now you know Train. Let's lift!"),
  ],
  MochiTourTab.body: [
    MochiTourStep('This is your body page. Let me explain'),
    MochiTourStep(
        "Switch here: Planned shows what's coming, Trained shows what you've done",
        target: MochiTourIds.bodyMode),
    MochiTourStep('Tap here to look back at past weeks',
        target: MochiTourIds.bodyCalendar),
    MochiTourStep(
        'This map shows your muscles. Tap any muscle to see its exercises',
        target: MochiTourIds.bodyMap),
    MochiTourStep('Flip between your front and back',
        target: MochiTourIds.bodySide),
    MochiTourStep(
        'Your weight and body measurements live here. Update them every week or two to see real change',
        target: MochiTourIds.bodyMeasurements),
    MochiTourStep('Your body, all in one place'),
  ],
  MochiTourTab.progress: [
    MochiTourStep("This is where you see how far you've come!"),
    MochiTourStep('Pick a time range: this week, this month or longer',
        target: MochiTourIds.progressRange),
    MochiTourStep(
        "Add photos here. Later you'll compare them and see the change",
        target: MochiTourIds.progressPhotos),
    MochiTourStep('Every day you showed up. Keep it going!',
        target: MochiTourIds.progressActivity),
    MochiTourStep('Which muscles you trained most, and which need more love',
        target: MochiTourIds.progressMuscles),
    MochiTourStep('Your lifts over time. Watch the numbers go up',
        target: MochiTourIds.progressExercises),
    MochiTourStep(
        'Down here: your body changes, your food and your daily trends',
        target: MochiTourIds.progressBody),
    MochiTourStep('Keep training and these charts will grow with you'),
  ],
};

/// The full first-login tour: what Mochi says while pointing at the next
/// tab's button, just before switching to it.
const mochiTourHandoff = <MochiTourTab, String>{
  MochiTourTab.train: "Now let's look at Train. I'll take you there",
  MochiTourTab.body: 'Next up: Body. Come with me',
  MochiTourTab.progress: "Last one: Progress. Let's go",
};

/// Mochi's goodbye after the full tour, back on Today.
const mochiTourFinale = "That's the whole tour! Let's get to work";
