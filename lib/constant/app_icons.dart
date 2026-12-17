import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:doctro/widgets/app_icon.dart' show AyurIcon;

/// An app icon: the Phosphor Regular glyph (drawn by [Icon]), its Fill
/// variant for selected states ([fill]), and the AyurEze icon that stands
/// for it when there is one ([ayur]; drawn by [AppIcon]). The same scheme
/// as the patient app's app_icons.dart.
class AppIconData extends PhosphorIconData {
  final PhosphorIconData fill;
  final AyurIcon? ayur;
  const AppIconData(int codePoint, this.fill, [this.ayur])
      : super(codePoint, 'Regular');
}

/// Every icon the app draws. Material names (without `_rounded`) map to
/// their Phosphor equivalent; the semantic names below them are aliases.
/// Doctor-critical meanings are pinned: [prescription] is the Rx glyph;
/// the call controls ([mic]/[micOff], [videoCall]/[videoCallOff],
/// [callEnd]) are Phosphor pairs (on, slashed) with no AyurEze swap, so the
/// on/off state reads the same in every place; warnings and red flags stay
/// warning shapes ([warningAmber], [reportProblem], [error], [emergency]).
abstract final class AppIcons {
  // Getters, so they follow light/dark when it changes. Deep green is a
  // text/icon colour here, so it gets a pale green in dark (adapt() keeps
  // deep greens, which suits fills, not icons).
  static Color get iconPrimary =>
      AppLook.pick(const Color(0xFF1D4A36), const Color(0xFF9AD3B6));
  static Color get iconSecondary =>
      AppLook.pick(const Color(0xFF5D6862), const Color(0xFFA5B4AB));
  static Color get iconAccent =>
      AppLook.pick(const Color(0xFF2F7A53), const Color(0xFF7CC4A0));

  static const accessTime = AppIconData(0xe19a, PhosphorIconsFill.clock, AyurIcon.clock);
  static const accountBalanceWallet = AppIconData(0xe68a, PhosphorIconsFill.wallet);
  static const accountCircle = AppIconData(0xe4c4, PhosphorIconsFill.userCircle, AyurIcon.profile);
  static const add = AppIconData(0xe3d4, PhosphorIconsFill.plus, AyurIcon.add);
  static const addAPhoto = AppIconData(0xe10e, PhosphorIconsFill.camera, AyurIcon.camera);
  static const addCircle = AppIconData(0xe3d6, PhosphorIconsFill.plusCircle);
  static const air = AppIconData(0xe5d2, PhosphorIconsFill.wind, AyurIcon.breath);
  static const alternateEmail = AppIconData(0xe0ac, PhosphorIconsFill.at);
  static const analytics = AppIconData(0xe150, PhosphorIconsFill.chartBar);
  static const arrowBackIos = AppIconData(0xe138, PhosphorIconsFill.caretLeft, AyurIcon.back);
  static const arrowBackIosNew = AppIconData(0xe138, PhosphorIconsFill.caretLeft, AyurIcon.back);
  static const arrowForward = AppIconData(0xe06c, PhosphorIconsFill.arrowRight, AyurIcon.forward);
  static const article = AppIconData(0xe0a8, PhosphorIconsFill.article, AyurIcon.document);
  static const assignment = AppIconData(0xe198, PhosphorIconsFill.clipboardText, AyurIcon.document);
  static const assignmentTurnedIn = AppIconData(0xe198, PhosphorIconsFill.clipboardText, AyurIcon.checkCircle);
  static const attachFile = AppIconData(0xe39a, PhosphorIconsFill.paperclip);
  static const autoAwesome = AppIconData(0xe6a2, PhosphorIconsFill.sparkle);
  static const badge = AppIconData(0xe6f6, PhosphorIconsFill.identificationBadge);
  static const block = AppIconData(0xe3de, PhosphorIconsFill.prohibit);
  static const business = AppIconData(0xe102, PhosphorIconsFill.buildings, AyurIcon.centre);
  static const cake = AppIconData(0xe780, PhosphorIconsFill.cake);
  static const calendarMonth = AppIconData(0xe10a, PhosphorIconsFill.calendarBlank, AyurIcon.appointment);
  static const calendarToday = AppIconData(0xe108, PhosphorIconsFill.calendar, AyurIcon.appointment);
  static const call = AppIconData(0xe3b8, PhosphorIconsFill.phone, AyurIcon.call);
  static const callEnd = AppIconData(0xe3bc, PhosphorIconsFill.phoneDisconnect);
  static const cameraAlt = AppIconData(0xe10e, PhosphorIconsFill.camera, AyurIcon.camera);
  static const cancel = AppIconData(0xe4f8, PhosphorIconsFill.xCircle, AyurIcon.cancel);
  static const cardMembership = AppIconData(0xe6f6, PhosphorIconsFill.identificationBadge);
  static const chatBubble = AppIconData(0xe168, PhosphorIconsFill.chatCircle, AyurIcon.chat);
  static const chatBubbleOutline = AppIconData(0xe16c, PhosphorIconsFill.chatCircleDots, AyurIcon.chat);
  static const check = AppIconData(0xe182, PhosphorIconsFill.check, AyurIcon.check);
  static const checkCircle = AppIconData(0xe184, PhosphorIconsFill.checkCircle, AyurIcon.checkCircle);
  static const chevronRight = AppIconData(0xe13a, PhosphorIconsFill.caretRight, AyurIcon.chevronRight);
  static const circle = AppIconData(0xe18a, PhosphorIconsFill.circle);
  static const clear = AppIconData(0xe4f6, PhosphorIconsFill.x, AyurIcon.close);
  static const close = AppIconData(0xe4f6, PhosphorIconsFill.x, AyurIcon.close);
  static const cloudOff = AppIconData(0xe1b6, PhosphorIconsFill.cloudSlash);
  static const cloudUpload = AppIconData(0xe1ae, PhosphorIconsFill.cloudArrowUp);
  static const copy = AppIconData(0xe1ca, PhosphorIconsFill.copy, AyurIcon.copy);
  static const delete = AppIconData(0xe4a6, PhosphorIconsFill.trash, AyurIcon.delete);
  static const deleteOutline = AppIconData(0xe4a6, PhosphorIconsFill.trash, AyurIcon.delete);
  static const description = AppIconData(0xe23a, PhosphorIconsFill.fileText, AyurIcon.document);
  static const done = AppIconData(0xe182, PhosphorIconsFill.check, AyurIcon.check);
  static const doneAll = AppIconData(0xe53a, PhosphorIconsFill.checks);
  static const download = AppIconData(0xe20c, PhosphorIconsFill.downloadSimple, AyurIcon.download);
  static const edit = AppIconData(0xe3b4, PhosphorIconsFill.pencilSimple, AyurIcon.edit);
  static const editCalendar = AppIconData(0xe714, PhosphorIconsFill.calendarPlus, AyurIcon.appointment);
  static const editNote = AppIconData(0xe34c, PhosphorIconsFill.notePencil, AyurIcon.edit);
  static const email = AppIconData(0xe218, PhosphorIconsFill.envelopeSimple, AyurIcon.mail);
  static const error = AppIconData(0xe4e2, PhosphorIconsFill.warningCircle, AyurIcon.alert);
  static const event = AppIconData(0xe7b4, PhosphorIconsFill.calendarDots, AyurIcon.appointment);
  static const eventAvailable = AppIconData(0xe712, PhosphorIconsFill.calendarCheck, AyurIcon.appointment);
  static const expandLess = AppIconData(0xe13c, PhosphorIconsFill.caretUp, AyurIcon.chevronUp);
  static const expandMore = AppIconData(0xe136, PhosphorIconsFill.caretDown, AyurIcon.chevronDown);
  static const favorite = AppIconData(0xe2a8, PhosphorIconsFill.heart);
  static const filterList = AppIconData(0xe268, PhosphorIconsFill.funnelSimple);
  static const flag = AppIconData(0xe244, PhosphorIconsFill.flag, AyurIcon.programme);
  static const flipCameraIos = AppIconData(0xe7a4, PhosphorIconsFill.cameraRotate);
  static const folder = AppIconData(0xe24a, PhosphorIconsFill.folder, AyurIcon.records);
  static const gridView = AppIconData(0xe464, PhosphorIconsFill.squaresFour);
  static const help = AppIconData(0xe3e8, PhosphorIconsFill.question, AyurIcon.help);
  static const history = AppIconData(0xe1a0, PhosphorIconsFill.clockCounterClockwise, AyurIcon.history);
  static const home = AppIconData(0xe2c2, PhosphorIconsFill.house, AyurIcon.home);
  static const hourglassTop = AppIconData(0xe2b4, PhosphorIconsFill.hourglassHigh);
  static const image = AppIconData(0xe2ca, PhosphorIconsFill.image);
  static const info = AppIconData(0xe2ce, PhosphorIconsFill.info, AyurIcon.info);
  static const insertDriveFile = AppIconData(0xe230, PhosphorIconsFill.file);
  static const keyboardArrowDown = AppIconData(0xe136, PhosphorIconsFill.caretDown, AyurIcon.chevronDown);
  static const keyboardArrowUp = AppIconData(0xe13c, PhosphorIconsFill.caretUp, AyurIcon.chevronUp);
  static const language = AppIconData(0xe288, PhosphorIconsFill.globe);
  static const list = AppIconData(0xe2f0, PhosphorIconsFill.list);
  static const localHospital = AppIconData(0xe844, PhosphorIconsFill.hospital, AyurIcon.doctor);
  static const locationOn = AppIconData(0xe316, PhosphorIconsFill.mapPin, AyurIcon.location);
  static const lock = AppIconData(0xe2fa, PhosphorIconsFill.lock, AyurIcon.lock);
  static const lockOutline = AppIconData(0xe308, PhosphorIconsFill.lockSimple, AyurIcon.lock);
  static const logout = AppIconData(0xe42a, PhosphorIconsFill.signOut, AyurIcon.logout);
  static const mail = AppIconData(0xe214, PhosphorIconsFill.envelope, AyurIcon.mail);
  static const medicalServices = AppIconData(0xe570, PhosphorIconsFill.firstAidKit, AyurIcon.doctor);
  static const medication = AppIconData(0xe700, PhosphorIconsFill.pill, AyurIcon.medicines);
  static const medicationLiquid = AppIconData(0xe79e, PhosphorIconsFill.flask, AyurIcon.medicines);
  static const menu = AppIconData(0xe2f0, PhosphorIconsFill.list);
  static const mic = AppIconData(0xe326, PhosphorIconsFill.microphone);
  static const micOff = AppIconData(0xe328, PhosphorIconsFill.microphoneSlash);
  static const monitorHeart = AppIconData(0xe2ac, PhosphorIconsFill.heartbeat, AyurIcon.heartPulse);
  static const moreVert = AppIconData(0xe208, PhosphorIconsFill.dotsThreeVertical);
  static const notifications = AppIconData(0xe0ce, PhosphorIconsFill.bell, AyurIcon.notifications);
  static const notificationsActive = AppIconData(0xe5e8, PhosphorIconsFill.bellRinging, AyurIcon.notifications);
  static const openInNew = AppIconData(0xe5de, PhosphorIconsFill.arrowSquareOut, AyurIcon.external);
  static const payment = AppIconData(0xe1d2, PhosphorIconsFill.creditCard, AyurIcon.card);
  static const payments = AppIconData(0xe588, PhosphorIconsFill.money, AyurIcon.card);
  static const people = AppIconData(0xe4d6, PhosphorIconsFill.users, AyurIcon.family);
  static const peopleAlt = AppIconData(0xe4d6, PhosphorIconsFill.users, AyurIcon.family);
  static const person = AppIconData(0xe4c2, PhosphorIconsFill.user, AyurIcon.profile);
  static const personOutline = AppIconData(0xe4c2, PhosphorIconsFill.user, AyurIcon.profile);
  static const phone = AppIconData(0xe3b8, PhosphorIconsFill.phone, AyurIcon.call);
  static const phoneAndroid = AppIconData(0xe1e0, PhosphorIconsFill.deviceMobile);
  static const phoneIphone = AppIconData(0xe1e0, PhosphorIconsFill.deviceMobile);
  static const photoLibrary = AppIconData(0xe836, PhosphorIconsFill.images);
  static const pictureAsPdf = AppIconData(0xe702, PhosphorIconsFill.filePdf, AyurIcon.document);
  static const playArrow = AppIconData(0xe3d0, PhosphorIconsFill.play);
  static const prescription = AppIconData(0xe7a2, PhosphorIconsFill.prescription);
  static const privacyTip = AppIconData(0xe412, PhosphorIconsFill.shieldWarning, AyurIcon.shieldCheck);
  static const psychology = AppIconData(0xe74e, PhosphorIconsFill.brain);
  static const radioButtonUnchecked = AppIconData(0xe18a, PhosphorIconsFill.circle);
  static const refresh = AppIconData(0xe036, PhosphorIconsFill.arrowClockwise, AyurIcon.refresh);
  static const removeCircle = AppIconData(0xe32c, PhosphorIconsFill.minusCircle);
  static const reportProblem = AppIconData(0xe4e4, PhosphorIconsFill.warningOctagon, AyurIcon.alert);
  static const schedule = AppIconData(0xe19a, PhosphorIconsFill.clock, AyurIcon.clock);
  static const school = AppIconData(0xe62c, PhosphorIconsFill.graduationCap);
  static const search = AppIconData(0xe30c, PhosphorIconsFill.magnifyingGlass, AyurIcon.search);
  static const selfImprovement = AppIconData(0xed5c, PhosphorIconsFill.personSimpleTaiChi, AyurIcon.therapy);
  static const send = AppIconData(0xe396, PhosphorIconsFill.paperPlaneRight, AyurIcon.send);
  static const settings = AppIconData(0xe270, PhosphorIconsFill.gear, AyurIcon.settings);
  static const share = AppIconData(0xe408, PhosphorIconsFill.shareNetwork, AyurIcon.share);
  static const shield = AppIconData(0xe40a, PhosphorIconsFill.shield, AyurIcon.shieldCheck);
  static const sms = AppIconData(0xe17a, PhosphorIconsFill.chatText, AyurIcon.chat);
  static const spa = AppIconData(0xe6cc, PhosphorIconsFill.flowerLotus, AyurIcon.therapy);
  static const star = AppIconData(0xe46a, PhosphorIconsFill.star, AyurIcon.star);
  static const stop = AppIconData(0xe46c, PhosphorIconsFill.stop, AyurIcon.stop);
  static const supportAgent = AppIconData(0xe584, PhosphorIconsFill.headset, AyurIcon.headset);
  static const systemUpdate = AppIconData(0xe1e2, PhosphorIconsFill.deviceMobileCamera);
  static const taskAlt = AppIconData(0xe184, PhosphorIconsFill.checkCircle, AyurIcon.checkCircle);
  static const thermostat = AppIconData(0xe5c6, PhosphorIconsFill.thermometer);
  static const timeline = AppIconData(0xe156, PhosphorIconsFill.chartLineUp, AyurIcon.programme);
  static const translate = AppIconData(0xe4a2, PhosphorIconsFill.translate);
  static const trendingDown = AppIconData(0xe4ac, PhosphorIconsFill.trendDown);
  static const trendingFlat = AppIconData(0xe06c, PhosphorIconsFill.arrowRight);
  static const trendingUp = AppIconData(0xe4ae, PhosphorIconsFill.trendUp);
  static const verified = AppIconData(0xe606, PhosphorIconsFill.sealCheck, AyurIcon.shieldCheck);
  static const verifiedUser = AppIconData(0xe40c, PhosphorIconsFill.shieldCheck, AyurIcon.shieldCheck);
  static const videoCall = AppIconData(0xe4da, PhosphorIconsFill.videoCamera);
  static const videoCallOff = AppIconData(0xe4dc, PhosphorIconsFill.videoCameraSlash);
  static const videocam = AppIconData(0xe4da, PhosphorIconsFill.videoCamera, AyurIcon.videoCall);
  static const videocamOff = AppIconData(0xe4dc, PhosphorIconsFill.videoCameraSlash);
  static const visibility = AppIconData(0xe220, PhosphorIconsFill.eye, AyurIcon.eye);
  static const visibilityOff = AppIconData(0xe224, PhosphorIconsFill.eyeSlash);
  static const warningAmber = AppIconData(0xe4e0, PhosphorIconsFill.warning, AyurIcon.warning);
  static const watch = AppIconData(0xe4e6, PhosphorIconsFill.watch);
  static const wc = AppIconData(0xe6e6, PhosphorIconsFill.genderIntersex);
  static const wifi = AppIconData(0xe4ea, PhosphorIconsFill.wifiHigh);

  // Semantic names.
  static const about = info;
  static const addFilled = addCircle;
  static const appointment = event;
  static const attach = attachFile;
  static const back = arrowBackIosNew;
  static const calendar = calendarMonth;
  static const calendarFilled = calendarMonth;
  static const camera = cameraAlt;
  static const chat = chatBubble;
  static const chatFilled = chatBubble;
  static const clock = schedule;
  static const date = calendarToday;
  static const doctor = localHospital;
  static const document = insertDriveFile;
  static const filter = filterList;
  static const forward = chevronRight;
  static const grid = gridView;
  static const homeFilled = home;
  static const hospital = business;
  static const language2 = translate;
  static const location = locationOn;
  static const medical = medicalServices;
  static const more = moreVert;
  static const notificationsFilled = notifications;
  static const password = lock;
  static const patient = people;
  static const photo = photoLibrary;
  static const privacy = privacyTip;
  static const profile = person;
  static const profileFilled = person;
  static const settingsFilled = settings;
  static const starFilled = star;
  static const subscription = cardMembership;
  static const terms = article;
  static const time = accessTime;
  static const upload = cloudUpload;
  static const wallet = accountBalanceWallet;
  static const warning = warningAmber;
}

/// The Phosphor Fill variant of [icon] for a selected or active state.
IconData filledIcon(IconData icon) => icon is AppIconData ? icon.fill : icon;
