import 'package:flutter/widgets.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:doctro/widgets/app_icon.dart' show AyurIcon;

/// An app icon: the AyurEze icon that draws it ([ayur]; drawn by
/// [AppIcon] as an outline, a filled or a two-tone picture). One family:
/// every icon the app draws is an AyurEze icon (Phosphor is gone). The
/// code point only keeps each name distinct for `==` and `find.byIcon`; no
/// font is behind it, so draw these with [AppIcon], never [Icon].
class AppIconData extends IconData {
  final AyurIcon ayur;
  const AppIconData(super.codePoint, this.ayur)
      : super(fontFamily: 'AyurEzeIcons');
}

/// Every icon the app draws. Material names (without `_rounded`) map to
/// the AyurEze icon for that meaning; the semantic names below them are
/// aliases. Doctor-critical meanings are pinned: [prescription] is the Rx
/// mark (never a plain page); the call controls are on/off pairs drawn
/// the same way ([mic]/[micOff], [videoCall]/[videoCallOff], [call]/
/// [callEnd]), so the state reads the same in every place; warnings and red
/// flags stay warning shapes ([warningAmber], [reportProblem], [error]).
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

  static const accessTime = AppIconData(0xe19a, AyurIcon.clock);
  static const accountBalanceWallet = AppIconData(0xe68a, AyurIcon.wallet);
  static const accountCircle = AppIconData(0xe4c4, AyurIcon.profile);
  static const add = AppIconData(0xe3d4, AyurIcon.add);
  static const addAPhoto = AppIconData(0xe10e, AyurIcon.camera);
  static const addCircle = AppIconData(0xe3d6, AyurIcon.addCircle);
  static const air = AppIconData(0xe5d2, AyurIcon.breath);
  static const alternateEmail = AppIconData(0xe0ac, AyurIcon.at);
  static const analytics = AppIconData(0xe150, AyurIcon.chart);
  static const arrowBackIos = AppIconData(0xe138, AyurIcon.back);
  static const arrowBackIosNew = AppIconData(0xe138, AyurIcon.back);
  static const arrowForward = AppIconData(0xe06c, AyurIcon.forward);
  static const article = AppIconData(0xe0a8, AyurIcon.document);
  static const assignment = AppIconData(0xe198, AyurIcon.document);
  static const assignmentTurnedIn = AppIconData(0xe198, AyurIcon.checkCircle);
  static const attachFile = AppIconData(0xe39a, AyurIcon.attach);
  static const autoAwesome = AppIconData(0xe6a2, AyurIcon.sparkle);
  static const badge = AppIconData(0xe6f6, AyurIcon.idCard);
  static const block = AppIconData(0xe3de, AyurIcon.block);
  static const business = AppIconData(0xe102, AyurIcon.centre);
  static const cake = AppIconData(0xe780, AyurIcon.cake);
  static const calendarMonth = AppIconData(0xe10a, AyurIcon.appointment);
  static const calendarToday = AppIconData(0xe108, AyurIcon.appointment);
  static const call = AppIconData(0xe3b8, AyurIcon.call);
  static const callEnd = AppIconData(0xe3bc, AyurIcon.callEnd);
  static const cameraAlt = AppIconData(0xe10e, AyurIcon.camera);
  static const cancel = AppIconData(0xe4f8, AyurIcon.cancel);
  static const cardMembership = AppIconData(0xe6f6, AyurIcon.idCard);
  static const chatBubble = AppIconData(0xe168, AyurIcon.chat);
  static const chatBubbleOutline = AppIconData(0xe16c, AyurIcon.chat);
  static const check = AppIconData(0xe182, AyurIcon.check);
  static const checkCircle = AppIconData(0xe184, AyurIcon.checkCircle);
  static const chevronRight = AppIconData(0xe13a, AyurIcon.chevronRight);
  static const circle = AppIconData(0xe18a, AyurIcon.radioOff);
  static const clear = AppIconData(0xe4f6, AyurIcon.close);
  static const close = AppIconData(0xe4f6, AyurIcon.close);
  static const cloudOff = AppIconData(0xe1b6, AyurIcon.cloudOff);
  static const cloudUpload = AppIconData(0xe1ae, AyurIcon.cloudUpload);
  static const copy = AppIconData(0xe1ca, AyurIcon.copy);
  static const darkMode = AppIconData(0xe51c, AyurIcon.moon);
  static const delete = AppIconData(0xe4a6, AyurIcon.delete);
  static const deleteOutline = AppIconData(0xe4a6, AyurIcon.delete);
  static const description = AppIconData(0xe23a, AyurIcon.document);
  static const done = AppIconData(0xe182, AyurIcon.check);
  static const doneAll = AppIconData(0xe53a, AyurIcon.checkDouble);
  static const download = AppIconData(0xe20c, AyurIcon.download);
  static const edit = AppIconData(0xe3b4, AyurIcon.edit);
  static const editCalendar = AppIconData(0xe714, AyurIcon.appointment);
  static const editNote = AppIconData(0xe34c, AyurIcon.edit);
  static const email = AppIconData(0xe218, AyurIcon.mail);
  static const error = AppIconData(0xe4e2, AyurIcon.alert);
  static const eventBusy = AppIconData(0xe646, AyurIcon.calendarOff);
  static const event = AppIconData(0xe7b4, AyurIcon.appointment);
  static const eventAvailable = AppIconData(0xe712, AyurIcon.appointment);
  static const expandLess = AppIconData(0xe13c, AyurIcon.chevronUp);
  static const expandMore = AppIconData(0xe136, AyurIcon.chevronDown);
  static const favorite = AppIconData(0xe2a8, AyurIcon.heart);
  static const filterList = AppIconData(0xe268, AyurIcon.filter);
  static const flag = AppIconData(0xe244, AyurIcon.programme);
  static const flipCameraIos = AppIconData(0xe7a4, AyurIcon.cameraFlip);
  static const folder = AppIconData(0xe24a, AyurIcon.records);
  static const gridView = AppIconData(0xe464, AyurIcon.grid);
  static const help = AppIconData(0xe3e8, AyurIcon.help);
  static const history = AppIconData(0xe1a0, AyurIcon.history);
  static const home = AppIconData(0xe2c2, AyurIcon.home);
  static const hourglassTop = AppIconData(0xe2b4, AyurIcon.hourglass);
  static const image = AppIconData(0xe2ca, AyurIcon.image);
  static const info = AppIconData(0xe2ce, AyurIcon.info);
  static const insertDriveFile = AppIconData(0xe230, AyurIcon.document);
  static const keyboardArrowDown = AppIconData(0xe136, AyurIcon.chevronDown);
  static const keyboardArrowUp = AppIconData(0xe13c, AyurIcon.chevronUp);
  static const language = AppIconData(0xe288, AyurIcon.globe);
  static const list = AppIconData(0xe2f1, AyurIcon.list);
  static const localHospital = AppIconData(0xe844, AyurIcon.doctor);
  static const locationOn = AppIconData(0xe316, AyurIcon.location);
  static const lock = AppIconData(0xe2fa, AyurIcon.lock);
  static const lockOutline = AppIconData(0xe308, AyurIcon.lock);
  static const logout = AppIconData(0xe42a, AyurIcon.logout);
  static const mail = AppIconData(0xe214, AyurIcon.mail);
  static const medicalServices = AppIconData(0xe570, AyurIcon.doctor);
  static const medication = AppIconData(0xe700, AyurIcon.medicines);
  static const medicationLiquid = AppIconData(0xe79e, AyurIcon.medicines);
  static const menu = AppIconData(0xe2f0, AyurIcon.menu);
  static const mic = AppIconData(0xe326, AyurIcon.mic);
  static const micOff = AppIconData(0xe328, AyurIcon.micOff);
  static const monitorHeart = AppIconData(0xe2ac, AyurIcon.heartPulse);
  static const moreVert = AppIconData(0xe208, AyurIcon.moreVert);
  static const notifications = AppIconData(0xe0ce, AyurIcon.notifications);
  static const notificationsActive = AppIconData(0xe5e8, AyurIcon.notifications);
  static const openInNew = AppIconData(0xe5de, AyurIcon.external);
  static const payment = AppIconData(0xe1d2, AyurIcon.card);
  static const payments = AppIconData(0xe588, AyurIcon.card);
  static const people = AppIconData(0xe4d6, AyurIcon.family);
  static const peopleAlt = AppIconData(0xe4d6, AyurIcon.family);
  static const person = AppIconData(0xe4c2, AyurIcon.profile);
  static const personOutline = AppIconData(0xe4c2, AyurIcon.profile);
  static const phone = AppIconData(0xe3b8, AyurIcon.call);
  static const phoneAndroid = AppIconData(0xe1e0, AyurIcon.mobile);
  static const phoneIphone = AppIconData(0xe1e0, AyurIcon.mobile);
  static const photoLibrary = AppIconData(0xe836, AyurIcon.images);
  static const pictureAsPdf = AppIconData(0xe702, AyurIcon.document);
  static const playArrow = AppIconData(0xe3d0, AyurIcon.play);
  static const prescription = AppIconData(0xe7a2, AyurIcon.prescription);
  static const privacyTip = AppIconData(0xe412, AyurIcon.shieldCheck);
  static const psychology = AppIconData(0xe74e, AyurIcon.mind);
  static const radioButtonUnchecked = AppIconData(0xe18a, AyurIcon.radioOff);
  static const refresh = AppIconData(0xe036, AyurIcon.refresh);
  static const removeCircle = AppIconData(0xe32c, AyurIcon.minusCircle);
  static const reportProblem = AppIconData(0xe4e4, AyurIcon.alert);
  static const schedule = AppIconData(0xe19a, AyurIcon.clock);
  static const school = AppIconData(0xe62c, AyurIcon.graduation);
  static const search = AppIconData(0xe30c, AyurIcon.search);
  static const selfImprovement = AppIconData(0xed5c, AyurIcon.therapy);
  static const send = AppIconData(0xe396, AyurIcon.send);
  static const settings = AppIconData(0xe270, AyurIcon.settings);
  static const share = AppIconData(0xe408, AyurIcon.share);
  static const shield = AppIconData(0xe40a, AyurIcon.shieldCheck);
  static const sms = AppIconData(0xe17a, AyurIcon.chat);
  static const spa = AppIconData(0xe6cc, AyurIcon.therapy);
  static const star = AppIconData(0xe46a, AyurIcon.star);
  static const stop = AppIconData(0xe46c, AyurIcon.stop);
  static const supportAgent = AppIconData(0xe584, AyurIcon.headset);
  static const systemUpdate = AppIconData(0xe1e2, AyurIcon.mobileUpdate);
  static const taskAlt = AppIconData(0xe184, AyurIcon.checkCircle);
  static const thermostat = AppIconData(0xe5c6, AyurIcon.thermometer);
  static const timeline = AppIconData(0xe156, AyurIcon.programme);
  static const translate = AppIconData(0xe4a2, AyurIcon.translate);
  static const trendingDown = AppIconData(0xe4ac, AyurIcon.trendDown);
  static const trendingFlat = AppIconData(0xe06c, AyurIcon.forward);
  static const trendingUp = AppIconData(0xe4ae, AyurIcon.trend);
  static const verified = AppIconData(0xe606, AyurIcon.shieldCheck);
  static const verifiedUser = AppIconData(0xe40c, AyurIcon.shieldCheck);
  static const videoCall = AppIconData(0xe4da, AyurIcon.videoCall);
  static const videoCallOff = AppIconData(0xe4dc, AyurIcon.videoOff);
  static const videocam = AppIconData(0xe4da, AyurIcon.videoCall);
  static const videocamOff = AppIconData(0xe4dc, AyurIcon.videoOff);
  static const visibility = AppIconData(0xe220, AyurIcon.eye);
  static const visibilityOff = AppIconData(0xe224, AyurIcon.eyeOff);
  static const warningAmber = AppIconData(0xe4e0, AyurIcon.warning);
  static const watch = AppIconData(0xe4e6, AyurIcon.watch);
  static const wc = AppIconData(0xe6e6, AyurIcon.male);
  static const wifi = AppIconData(0xe4ea, AyurIcon.wifi);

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
