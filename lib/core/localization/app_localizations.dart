import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// AppLocalizations handles multi-language translation and RTL layout.
/// Supported languages:
/// - English ('en')
/// - Arabic ('ar') with native right-to-left (RTL) reading flow
/// - Amharic ('am') with authentic Ge'ez typography
class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('en'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  bool get isRtl => locale.languageCode == 'ar';
  TextDirection get textDirection =>
      isRtl ? TextDirection.rtl : TextDirection.ltr;

  static final Map<String, Map<String, String>> _localizedValues = {
    // =========================================================================
    // ENGLISH
    // =========================================================================
    'en': {
      // General & Common
      'appName': 'Kheyrukum Islamic Center',
      'greeting': 'Assalamu Alaikum',
      'save': 'Save',
      'cancel': 'Cancel',
      'delete': 'Delete',
      'confirm': 'Confirm',
      'close': 'Close',
      'retry': 'Retry',
      'search': 'Search',
      'live': 'LIVE',
      'all': 'All',
      'pending': 'Pending',
      'submitted': 'Submitted',
      'approved': 'Approved',
      'rejected': 'Rejected',
      'overdue': 'Overdue',
      'none': 'None',
      'viewAll': 'View all',
      'post': '+ Post',
      'optional': 'Optional',
      'submit': 'Submit',
      'create': 'Create',
      'edit': 'Edit',
      'update': 'Update',
      'loading': 'Loading...',
      'copiedToClipboard': 'Copied to clipboard.',
      'yes': 'Yes',
      'no': 'No',
      'today': 'Today',
      'yesterday': 'Yesterday',
      'now': 'Now',

      // Navigation Bar
      'navHome': 'Home',
      'navCircles': 'Classes',
      'navMessages': 'Messages',
      'navResources': 'Homework',
      'navHomework': 'Homework',
      'navMore': 'More',

      // Roles
      'roleSuperadmin': 'Superadmin',
      'roleAdmin': 'Director',
      'roleTeacher': 'Ustaz',
      'roleParent': 'Parent',
      'roleStudent': 'Student',

      // Auth & Splash
      'welcomeBack': 'Welcome Back',
      'signInToAccount': 'Sign in to Kheyrukum Portal',
      'createAccount': 'Create Account',
      'haveInviteCode': 'Have an Invitation Code?',
      'signIn': 'Sign In',
      'signUp': 'Create Account',
      'email': 'Email Address',
      'password': 'Password',
      'forgotPassword': 'Forgot Password?',
      'resetPassword': 'Reset Password',
      'enterEmailAndPassword': 'Please enter your email and password.',
      'invitationCode': 'Invitation Code',
      'joinWithCode': 'Activate Account',
      'loadingPortal': 'Preparing your portal...',

      // Dashboard
      'academyOverview': 'ACADEMY OVERVIEW',
      'quickActions': 'Quick Actions',
      'schoolAnnouncements': 'School Announcements',
      'officialCirculars': 'Official circulars and schedule notices',
      'studentsCount': 'Students',
      'circlesCount': 'Classes',
      'ustazsCount': 'Ustazs',
      'postNotice': 'Post Notice',
      'inviteCodes': 'Invite Codes',
      'addStudent': 'Add Student',
      'studyCircles': 'Classes',
      'centerManagement': 'Center Management',
      'dailyHifzSummary': 'Daily Hifz & Attendance Summary',

      // Student Enrollment
      'enrollStudent': 'Enroll New Student',
      'studentFullName': 'Student Full Name',
      'studentAge': 'Student Age (Years)',
      'studentPhoto': 'Photo (Optional)',
      'assignedCircle': 'Assigned Class',
      'parentLinkage': 'Parent Linkage',
      'startingMilestone': 'Starting Memorization Milestone',
      'juzLabel': 'Juz (1-30)',
      'surahLabel': 'Surah (1-114)',
      'parentEmailOptional': 'Parent Email (Optional)',

      // User Management
      'userManagement': 'User Management',
      'teachersTab': 'Teachers',
      'parentsTab': 'Parents',
      'adminsTab': 'Admins',
      'invitesTab': 'Invites',
      'promoteUser': 'Promote / Change Role',
      'suspendUser': 'Suspend Account',
      'reactivateUser': 'Reactivate Account',
      'removeUser': 'Remove User',
      'updatePhoto': 'Update Photo',
      'activeStatus': 'Active',
      'suspendedStatus': 'Suspended',

      // Fees & Payments
      'tuitionAndFees': 'Tuition & Fees',
      'issueFee': 'Issue Fee',
      'feeStartDate': 'Fee Start Date',
      'feeAmount': 'Fee Amount',
      'feeMonth': 'Tuition Month',
      'monthlyFeeReminder': 'Monthly Tuition Fee Reminder',
      'uploadReceipt': 'Upload Receipt',
      'receiptProof': 'Bank Receipt Proof',
      'verifyReceipt': 'Verify Receipt',
      'approvePayment': 'Approve Payment',
      'rejectPayment': 'Reject Payment',
      'accessRestrictedFees':
          'Payment records are restricted to Super Administrators and Parents.',
      'sendMonthlyReminders': 'Send Monthly Reminders',
      'allPayments': 'All',
      'pendingReview': 'In Review',
      'collectedTotal': 'Collected',
      'markAsPaid': 'Mark Cash Paid',
      'accountNumber': 'Account No.',
      'schoolPaymentDetails': 'Center Tuition Transfer Details',

      // Messaging & Chat
      'messagesSubtitleAdmin': 'Direct conversations with Ustazs & parents',
      'messagesSubtitleTeacher': 'Class parents, fellow teachers & Director',
      'messagesSubtitleParent': 'Direct channels with Ustaz & Director',
      'searchChatsHint': 'Search chats, parents or classes...',
      'ustazDirect': "Child's Ustaz",
      'directorDirect': 'Center Director',
      'classParents': 'Class Parents',
      'allContacts': 'All Contacts',
      'noConversationsYet': 'No conversations yet',
      'noChatsMatching': 'No chats found',
      'startNewChat': 'Start New Chat',
      'clearSearch': 'Clear Search',
      'loadingConversations': 'Loading conversations...',
      'couldNotLoadMessages': 'Could Not Load Messages',
      'newChat': 'New Chat',
      'chooseContactSubtitle': 'Choose a verified school contact',
      'filterContactsHint': 'Filter contacts by name, email or role...',
      'noContactsAvailable': 'No Contacts Available',
      'writeMessageHint': 'Write a message...',
      'holdMicHint': 'Hold microphone button to record a voice note.',
      'deleteMessage': 'Delete Message',
      'deleteMessageConfirm':
          'This will remove the message for everyone in this chat.',
      'editMessage': 'Edit Message',
      'copyMessageText': 'Copy Message Text',
      'shareAttachment': 'Share Attachment',
      'voiceMessage': 'Voice message',
      'photoAttachment': 'Photo',
      'documentAttachment': 'Document',

      // Students, Attendance & Homework
      'studentRoster': 'Student Roster',
      'dailyAttendance': 'Daily Attendance',
      'present': 'Present',
      'lateStatus': 'Late',
      'absent': 'Absent',
      'excused': 'Excused',
      'weeklyReport': 'Weekly Report',
      'weeklyReports': 'Weekly Reports',
      'requestExcuse': 'Request Excuse',
      'submitExcuse': 'Submit Excuse',
      'approveAndExcuse': 'Approve & Excuse',
      'decline': 'Decline',
      'markAllPresent': 'Mark All Present',
      'sabaq': 'Sabaq (New Lesson)',
      'sabqi': 'Sabqi (Recent Revision)',
      'manzil': 'Manzil (Retention)',
      'tajweedEvaluation': 'Tajweed Evaluation',
      'assignedHomework': 'Quran & Tajweed Homework',
      'assignHomework': 'Assign Quran Homework',
      'practiceAtHome': 'Practice at Home',
      'confirmPractice': 'Confirm Practice',
      'endorseSubmission': 'Endorse Submission',
      'submitEndorsement': 'Submit Endorsement',
      'createHalaqahCircle': 'Create Class',
      'manageCircles': 'Manage Classes',

      // Announcements & Invites
      'schoolCirculars': 'School Circulars & Notices',
      'postAnnouncement': 'Post Announcement',
      'targetAudience': 'Target Audience',
      'everyone': 'Everyone',
      'teachersOnly': 'Teachers Only',
      'parentsOnly': 'Parents Only',
      'urgentNotice': 'Mark as Urgent Notice',
      'generateInviteCode': 'Generate Invite Code',
      'selectRole': 'Select Target Role',

      // Settings & Account Management
      'portalSettings': 'Portal Settings',
      'portalSettingsSubtitle': 'Appearance, language & account security',
      'appearance': 'APPEARANCE',
      'language': 'LANGUAGE / اللغات / ቋንቋ',
      'warmSanctuary': 'Light Theme',
      'emeraldNight': 'Dark Theme',
      'systemTheme': 'System',
      'daylightIvory': 'Always Light',
      'midnightPine': 'Always Dark',
      'systemAuto': 'Match Device',
      'accountAndSecurity': 'ACCOUNT & SECURITY',
      'editProfile': 'Edit Profile',
      'editNameAndPhone': 'Edit Name & Phone',
      'fullName': 'Full Name',
      'phoneOptional': 'Phone Number (Optional)',
      'emailAddress': 'Email Address',
      'changePassword': 'Change Password',
      'newPassword': 'New Password',
      'confirmPassword': 'Confirm New Password',
      'passwordsDoNotMatch': 'Passwords do not match.',
      'passwordTooShort': 'Password must be at least 6 characters.',
      'passwordUpdated': 'Password updated successfully.',
      'profileUpdated': 'Profile details updated.',
      'profilePhotoUpdated': 'Profile photo updated successfully.',
      'profilePhotoRemoved': 'Profile photo removed.',
      'chooseFromGallery': 'Choose from Gallery',
      'takePhoto': 'Take Photo',
      'removePhoto': 'Remove Photo',
      'notifications': 'NOTIFICATIONS & ABOUT',
      'notificationsEnabled': 'Push Notifications Active',
      'notificationsDisabled': 'Notifications Disabled',
      'enableNotifications': 'Enable Alerts',
      'aboutApp': 'Kheyrukum Portal',
      'appVersion': 'Version 2.0 • Production Build',
      'signOut': 'Sign Out',
      'signOutConfirm': 'Are you sure you want to sign out of your account?',

      // Offline-First & Auto-Sync
      'offlineModeViewingSaved': 'Offline mode — viewing saved data',
      'offlinePendingChanges': 'changes saved locally',
      'offlineWillSync': 'Will sync automatically',
      'syncingPendingChanges': 'Syncing pending changes...',
      'failedSyncTapToReview': 'changes couldn\'t sync — Tap to review',
      'allChangesSynced': 'All changes synced',
      'syncAndOfflineStorage': 'Sync & Offline Storage',
      'syncQueueSubtitle': 'Pending offline writes & media uploads',
      'syncNow': 'Sync Now',
      'retryAll': 'Retry All',
      'discard': 'Discard',
      'noPendingChanges': 'No Pending Changes',
      'allCaughtUpMessage':
          'All saved attendance, reports, messages, and receipts are synced with the cloud.',
      'lastSynced': 'Last synced',
      'neverSynced': 'Not yet synced in this session',
      'statusOnline': 'Online',
      'statusOffline': 'Offline',
      'internetRequiredAction': 'Internet connection required for this action.',
      'signOutUnsyncedWarning':
          'You have unsynced offline changes that will be permanently lost if you sign out before reconnecting.',
      'savedOfflineQueued':
          'Saved offline — will sync automatically when connected.',
      'syncingStatus': 'Syncing',
      'openStatus': 'Open',
      'currentJuzMetric': 'Current Juz',
      'ayahMetric': 'Ayah',
      'ayahValueLabel': 'Ayah {ayah}',
      'receiptAttachedInspect': 'Receipt Screenshot Attached • Tap to Inspect',
      'studentGender': 'Gender',
      'male': 'Male',
      'female': 'Female',
      'editStudent': 'Edit Student',
      'studentEnrolledMsg': 'Student "{name}" enrolled successfully.',
      'studentUpdatedMsg': 'Updated "{name}" successfully.',
      'enrollmentFailedMsg': 'Enrollment failed: {error}',
      'updateFailedMsg': 'Update failed: {error}',
      'noHalaqahsYetMsg': 'No classes yet. Create one first.',
      'parentFallbackWithValue': '{name} ({contact})',
      'portalTagline': 'Parent & Teacher Quranic Collaborative Portal',
      'roleGroup': 'Group',
      'userFallback': 'User',
      'administratorTitle': 'Administrator',
      'centerDirectorTitle': 'Center Director',
      'centerAdministrationTitle': 'Center Administration',
      'assignedUstazTitle': 'Assigned Ustaz',
      'studyCircleFallback': 'Class',
      'accessRestrictedTitle': 'Access Restricted',
      'sessionPermissionsUnverified': 'Your session permissions could not be verified.',
      'unknownError': 'Unknown error',
      'unableToConnectServer': 'Unable to connect to server.',
      'justNow': 'Just now',
      'minutesAgo': '{count}m ago',
      'minutesShort': '{count}m',
      'hoursAgo': '{count}h ago',
      'amLabel': 'AM',
      'pmLabel': 'PM',
      'reminderTag': 'REMINDER',
      'noticeTag': 'NOTICE',
      'timeForPrayerDefault': 'Time for Prayer',
      'prayerReminderBodyDefault': 'Take a peaceful moment to remember Allah.',
      'adhanPrayerReminderTitle': 'Adhan & Prayer Reminder',
      'understood': 'Understood',
      'savingProgress': 'Saving...',
      'submittingProgress': 'Submitting...',
      'assigningProgress': 'Assigning...',
      'changeAction': 'Change',
      'copyAction': 'Copy',
      'copyCodeTooltip': 'Copy Code',
      'copiedCodeMsg': 'Copied "{code}" to clipboard.',
      'copiedLabelMsg': '{label} copied to clipboard.',
      'activeTag': 'ACTIVE',
      'usedTag': 'USED',
      'activeLabel': 'Active',
      'reviewAction': 'Review',
      'juzOf30': 'Juz {juz} of 30',
      'juzShort': 'Juz {juz}',
      'juzSurahAyahSummary': 'Juz {juz} • {surah}, Ayah {ayah}',
      'languageEnglishLabel': 'English',
      'languageArabicLabel': 'Arabic',
      'languageAmharicLabel': 'Amharic',
      'studentCountOne': '1 Student Enrolled',
      'studentCountMany': '{count} Students Enrolled',
      'ustazStudentsMeta': 'Ustaz: {name} • {countLabel}',
      'dailyCurriculumDesc': 'Daily Curriculum: Sabaq (new memorization), Sabqi (recent revision), and Manzil (cumulative revision). Record daily attendance and keep parents updated.',
      'classRosterHeader': 'CLASS ROSTER',
      'noStudentsCurrentlyAssigned': 'No students currently assigned.',
      'manageUsersSubtitle': 'Manage teachers, parents, class assignments & access',
      'manageCirclesSubtitle': 'Create classes, assign Ustazs & view enrollment',
      'generateInvitesSubtitle': 'Generate sign-up codes for teachers & parents',
      'rosterAndCurriculumMeta': '{circle} • Roster & Curriculum',
      'broadcastNoticesSubtitle': 'Broadcast notices to parents & teachers',
      'parentFeesSubtitle': 'Upload bank receipts & check monthly fee status',
      'adminFeesSubtitle': 'Issue monthly tuition, verify receipts & overdue alerts',
      'centerSetupTitle': 'Center Setup',
      'completeOnboardingSubtitle': 'Complete onboarding to launch all classes',
      'stepsOf3': '{count} of 3',
      'checklistStep1': 'Create a class',
      'checklistStep2': 'Generate a teacher invite code',
      'checklistStep3': 'Enroll your first student',
      'createFirstHalaqahAction': 'Create First Class',
      'generateTeacherCodeAction': 'Generate Teacher Invite Code',
      'enrollFirstStudentAction': 'Enroll First Student',
      'assignedStudyCircleHeader': 'ASSIGNED CLASS',
      'studentsBadgeLabel': '{count} Students',
      'studentBadgeOne': '1 Student',
      'todaysAttendanceLabel': 'Today\'s Attendance',
      'markedProgressLabel': '{marked} / {total} marked',
      'pendingExcusesNoticeOne': '1 pending absence excuse to review',
      'pendingExcusesNoticeMany': '{count} pending absence excuses to review',
      'takeAttendanceAction': 'Take Attendance',
      'homeworkLabel': 'Homework',
      'familyLearningHubHeader': 'FAMILY LEARNING HUB',
      'welcomeParentFallback': 'Welcome Parent',
      'enrolledCountBadge': '{count} Enrolled',
      'todayAttBadge': 'Today: {status}',
      'noChildrenLinkedBanner': 'No children linked to your account yet. Please contact center administration.',
      'learningProgressAction': 'Learning Progress',
      'noAnnouncementsTitle': 'No announcements yet',
      'noAnnouncementsDesc': 'Official circulars and center notices will appear here as soon as they are published.',
      'pinnedTag': 'Pinned',
      'centerNoticeTag': 'CENTER NOTICE',
      'attachmentFallback': 'Attachment',
      'tapToOpenConvo': 'Tap to open conversation',
      'messageClassParentTitle': 'Message Class Parent',
      'selectParentFromCircle': 'Select a parent from {circle}',
      'noStudentsInClassTitle': 'No students in class',
      'noStudentsInCircleMsg': 'No students are currently assigned to your class.',
      'noLinkedParentMsg': '{name} does not have a linked parent account yet.',
      'couldNotOpenChatMsg': 'Could not open chat: {error}',
      'couldNotStartChatMsg': 'Could not start chat: {error}',
      'adminMessagingHubTitle': 'Admin Messaging Hub',
      'adminMessagingHubSubtitle': 'Start a direct chat or class group',
      'messageTeacherOrParent': 'Message Teacher or Parent',
      'browseActiveContacts': 'Browse all active staff and parent contacts',
      'studyCircleParentsGroupFallback': 'Class Parents Group',
      'failedToCreateGroupMsg': 'Failed to create group: {error}',
      'createParentGroupTitle': 'Create Class Parents Group',
      'createParentGroupSubtitle': 'Group discussion with class parents',
      'studentContactMeta': 'Student: {name} • {phone}',
      'tajweedAndRecitationHeader': 'TAJWEED & RECITATION',
      'assignSurahGoalsHint': 'Assign Surah goals and Tajweed rules to your class. Review submissions when parents log home practice.',
      'noHomeworkFoundTitle': 'No Homework Tasks Found',
      'noHomeworkForCircleMsg': 'No homework has been assigned for {circle} yet. Tap "{action}" to give your students their first recitation goal.',
      'practicedAtHomeCount': '{completed} of {total} Practiced at Home',
      'noStudentsInHalaqahTitle': 'No students in class',
      'noEnrolledStudentsHalaqahMsg': 'No enrolled students found for this class.',
      'reviewedStatus': 'Reviewed',
      'practicedStatus': 'Practiced',
      'needsPracticeStatus': 'Needs Practice',
      'homeRepetitionsLine': 'Home Repetitions: {count}x recited with parent',
      'parentNoteQuote': 'Parent Note: "{note}"',
      'ratingExcellent': 'Excellent',
      'ratingVeryGood': 'Very Good',
      'ratingGood': 'Good',
      'ratingNeedsRevision': 'Needs Revision',
      'ratingFeedbackLine': 'Rating: {rating} • "{feedback}"',
      'submissionEndorsedMsg': 'Submission endorsed for {name}.',
      'homeworkAssignedMsg': 'Homework assigned successfully.',
      'noLinkedChildrenTitle': 'No Linked Children',
      'noLinkedChildrenDesc': 'No children are currently linked to your parent account. Contact center administration to enroll your children.',
      'tasksCountBadge': '{count} Tasks',
      'noHomeworkAssignedTitle': 'No Homework Tasks Assigned',
      'ustazNoHomeworkYetMsg': 'Ustaz has not posted any homework tasks for {name}\'s class yet.',
      'surahAyahRange': '{surah} (Ayahs {from}–{to})',
      'surahAyahWithTeacher': '{surah} (Ayahs {from}–{to}) • Ustaz: {teacher}',
      'dueDateLabel': 'Due: {date}',
      'completedRepetitionsLine': 'Completed: {count}x recited at home',
      'yourNoteQuote': 'Your Note: "{note}"',
      'ustazGradeLine': 'Ustaz Grade: {rating}',
      'feedbackQuote': 'Feedback: "{feedback}"',
      'markedPracticedMsg': 'Marked practiced for {name}. Ustaz notified.',
      'totalAssignmentsMeta': '{count} total assignments across classes',
      'noHomeworkRecordedTitle': 'No Homework Tasks Recorded',
      'teachersNoHomeworkYetMsg': 'Teachers have not created any homework tasks across any classes yet.',
      'defaultEndorseFeedback': 'Masha\'Allah excellent recitation with clear Tajweed.',
      'gradePracticeTitle': 'Grade {name}\'s Practice',
      'recitationRatingLabel': 'Recitation Rating',
      'ustazFeedbackLabel': 'Ustaz Feedback / Advice',
      'ustazFeedbackHint': 'Enter guidance for parent and student...',
      'failedEndorseMsg': 'Failed to submit endorsement: {error}',
      'defaultHomeworkTitle': 'Surah Memorization & Tajweed',
      'defaultTajweedFocus': 'Ghunnah & Ikhfa Rules',
      'defaultHomeworkInstructions': 'Recite each verse at least 3 times focusing on correct elongation and nasalization.',
      'circlePrefixLabel': 'Class: {circle}',
      'assignmentTitleLabel': 'Assignment Title',
      'assignmentTitleHint': 'e.g. Surah Al-Mulk Practice',
      'surahNameLabel': 'Surah Name',
      'fromAyahLabel': 'From Ayah',
      'toAyahLabel': 'To Ayah',
      'tajweedFocusLabel': 'Tajweed Rule Focus',
      'tajweedFocusHint': 'e.g. Qalqalah, Ghunnah, Madd',
      'instructionsParentsStudentsLabel': 'Instructions for Parents & Students',
      'changeDateAction': 'Change Date',
      'failedAssignHomeworkMsg': 'Failed to assign homework: {error}',
      'defaultPracticeNote': 'Recited smoothly with parent.',
      'practiceForStudentTitle': 'Practice for {name}',
      'repetitionsQuestion': 'How many times did your child recite at home?',
      'repetitionsCountLabel': '{count} Repetitions',
      'parentNotesOptionalLabel': 'Parent Notes (Optional)',
      'parentNotesHint': 'e.g. Read smoothly, struggled on Ayah 7...',
      'failedSavePracticeMsg': 'Failed to save practice: {error}',
      'assignedClassHeader': 'ASSIGNED CLASS',
      'allPresentSuccessMsg': 'All class students marked Present. Parents notified.',
      'failedMarkAttendanceMsg': 'Failed to mark attendance: {error}',
      'allPresentAction': 'All Present',
      'pendingAbsenceExcusesTitle': 'Pending Absence Excuses ({count})',
      'submittedByParentsSubtitle': 'Submitted by parents for review',
      'reasonLabelValue': 'Reason: {reason}',
      'absenceExcuseApprovedMsg': 'Absence excuse approved for {name}.',
      'failedApproveRequestMsg': 'Failed to approve request: {error}',
      'failedDeclineRequestMsg': 'Failed to decline request: {error}',
      'classAttendanceSheetTitle': 'Class Attendance Sheet',
      'classAttendanceSheetSubtitle': 'Tap a status to record attendance; parents are notified automatically.',
      'noStudentsInThisCircleTitle': 'No students enrolled in this class',
      'studentsAssignedByAdminMsg': 'Students assigned to {circle} by administration will appear here.',
      'attendanceForDateLabel': 'Attendance for {date}',
      'todayDateParens': 'Today ({date})',
      'messageParentAction': 'Message Parent',
      'attendanceHistoryTitle': 'Attendance History',
      'studentMarkedStatusMsg': '{name} marked {status}. Parent notified.',
      'failedSaveAttendanceMsg': 'Failed to save attendance: {error}',
      'noChildrenLinkedTitle': 'No Children Linked',
      'whenAdminEnrollsChildMsg': 'When center administration enrolls your child and links them to your account, their Quran progress and attendance will appear here.',
      'myEnrolledChildrenHeader': 'My Enrolled Children ({count})',
      'messageUstazAction': 'Message Ustaz',
      'quranMemorizationProgressTitle': 'Quran Memorization Progress',
      'unrecordedStatus': 'Unrecorded',
      'declinedStatus': 'Declined',
      'excuseReasonLine': 'Excuse: {reason}',
      'noAttendanceLoggedTitle': 'No attendance logged yet',
      'dailyAttendanceAppearHereMsg': 'Daily attendance entries recorded by Ustaz will appear here.',
      'weeklyQuranProgressReportsTitle': 'Weekly Quran Progress Reports',
      'sabaqSabqiManzilSubtitle': 'Sabaq, Sabqi, Manzil & Tajweed evaluations',
      'noWeeklyReportsTitle': 'No weekly reports yet',
      'weeklyReportsAppearHereMsg': 'Weekly memorization and Tajweed evaluations will appear here once published.',
      'parentContactLine': 'Parent: {name}{contact}',
      'removeStudentConfirmTitle': 'Remove {name}?',
      'removeStudentConfirmBody': 'This will permanently remove this student and their linked records from the roster.',
      'removeAction': 'Remove',
      'removedStudentMsg': 'Removed {name} from roster.',
      'failedRemoveStudentPermsMsg': 'Failed to remove student. Please check permissions.',
      'failedRemoveStudentMsg': 'Failed to remove student: {error}',
      'removeStudentMenuLabel': 'Remove Student',
      'attendanceShortTab': 'Attendance',
      'reportShortTab': 'Report',
      'messageShortAction': 'Message',
      'attendanceLogTitle': 'Attendance Log: {name}',
      'noAttendanceRecordedYet': 'No attendance recorded yet.',
      'attendanceRecordedNotifyMsg': 'Attendance recorded. Parent {name} notified.',
      'weeklyReportPostedNotifyMsg': 'Weekly report posted. Parent {name} notified.',
      'defaultAttendedOnTime': 'Attended class on time',
      'weekOfDateLabel': 'Week of {date}',
      'ustazNotesQuote': 'Ustaz Notes: "{notes}"',
      'absenceExcuseSubmittedMsg': 'Absence excuse submitted for {name}. Ustaz notified.',
      'reasonMedical': 'Medical / Illness',
      'reasonFamilyEmergency': 'Family Emergency',
      'reasonSchoolExam': 'School Academic Exam',
      'reasonTravel': 'Travel / Out of Town',
      'reasonPersonal': 'Personal Reason',
      'editRemarksTitle': 'Edit Remarks: {name}',
      'teacherRemarksLabel': 'Teacher Remarks / Notes',
      'failedSaveNoteMsg': 'Failed to save note: {error}',
      'saveNoteAction': 'Save Note',
      'dailyAttendanceTitle': 'Daily Attendance: {name}',
      'statusFieldLabel': 'Status',
      'teacherRemarksShortLabel': 'Teacher Remarks',
      'saveAndNotifyAction': 'Save & Notify',
      'defaultSabaqSample': 'Surah Al-Mulk (1-15)',
      'defaultSabqiSample': 'Surah Al-Qalam (1-20)',
      'defaultManzilSample': 'Juz 29 Retention',
      'defaultReportRemarks': 'Consistent Tajweed articulation.',
      'weeklyReportTitle': 'Weekly Report: {name}',
      'sabaqNewLessonLabel': 'Sabaq (New Lesson)',
      'sabqiRecentRevisionLabel': 'Sabqi (Recent Revision)',
      'manzilRetentionLabel': 'Manzil (Retention)',
      'ustazEvaluationNotesLabel': 'Ustaz Evaluation Notes',
      'failedSubmitReportMsg': 'Failed to submit report: {error}',
      'submitAndNotifyAction': 'Submit & Notify',
      'defaultExcuseNote': 'Feeling unwell and needs rest at home.',
      'requestExcuseTitle': 'Request Excuse: {name}',
      'dateLineLabel': 'Date: {date}',
      'reasonForAbsenceLabel': 'Reason for Absence',
      'parentExplanationLabel': 'Parent Explanation',
      'parentExplanationHint': 'Enter reason details for the teacher...',
      'failedSubmitExcuseMsg': 'Failed to submit excuse: {error}',
      'cbeBankName': 'Commercial Bank of Ethiopia (CBE)',
      'telebirrAccountLabel': 'Telebirr Mobile Account',
      'cbeMobileBanking': 'CBE Mobile Banking',
      'telebirrMobile': 'Telebirr Mobile',
      'cashDepositLabel': 'Cash Deposit',
      'cashSlipLabel': 'Cash Slip',
      'paymentVerificationRejectedTitle': 'Payment Verification Rejected',
      'reuploadValidReceiptAction': 'Re-upload Valid Receipt',
      'monthlyTuitionHeader': 'MONTHLY TUITION',
      'studentLineLabel': 'Student: {name}',
      'perMonthlyFeeSuffix': '/ Monthly Fee',
      'verifiedApprovedByLine': 'Verified & approved by {name}.',
      'receiptUploadedVerifyingMsg': 'Receipt uploaded. Administration is verifying your payment.',
      'uploadReceiptScreenshotAction': 'Upload Payment Receipt Screenshot',
      'noTuitionDueTitle': 'No Tuition Due At This Time',
      'noTuitionDueDesc': 'When center administration issues monthly tuition fees for your student, your invoices will appear here.',
      'paymentHistoryCount': 'Payment History ({count})',
      'toReviewTab': 'To Review',
      'receiptsAwaitingReviewTitle': 'Receipts Awaiting Review ({count})',
      'actionRequiredTag': 'Action Required',
      'overdueAccountsTitle': 'Overdue Accounts ({count})',
      'pastDueTag': 'Past Due',
      'tuitionRecordsTitle': 'Tuition Records ({count})',
      'plusIssueTuition': '+ Issue Tuition',
      'noTuitionIssuedTitle': 'No Tuition Fees Issued Yet',
      'noTuitionIssuedDesc': 'Issue monthly tuition fees to enrolled students so parents can make payments and upload receipts.',
      'issueFirstTuitionAction': 'Issue First Tuition Fee',
      'parentEmailLine': 'Parent: {name} ({email})',
      'overdueUpperTag': 'OVERDUE',
      'overdueAlertDispatchedMsg': 'Overdue alert dispatched for {name}.',
      'sendAlertAction': 'Send Alert',
      'paymentApprovedForMsg': 'Payment approved for {name}.',
      'rejectAction': 'Reject',
      'approveAction': 'Approve',
      'amountLineLabel': 'Amount: {amount} ETB',
      'viewReceiptAction': 'View Receipt',
      'rejectionReasonQuote': 'Rejection Reason: "{reason}"',
      'noStudentsEnrolledAlertTitle': 'No Students Enrolled',
      'addOneStudentBeforeTuitionMsg': 'Please add at least one student in the Classes tab before issuing tuition fees.',
      'receiptInspectorTitle': 'Receipt Inspector',
      'couldNotLoadReceiptImage': 'Could not load receipt image',
      'tapToZoomHint': 'Tap to Zoom',
      'paymentSummaryHeader': 'PAYMENT SUMMARY',
      'rejectWithReasonAction': 'Reject with Reason',
      'receiptImageTitle': 'Receipt Image',
      'enterTuitionMonthError': 'Please enter the tuition month label.',
      'enterValidTuitionAmountError': 'Please enter a valid tuition fee amount (> 0).',
      'tuitionIssuedForMsg': 'Tuition issued for {name}.',
      'defaultReceiptNote': 'Payment completed via mobile banking.',
      'receiptSubmittedSuccessMsg': 'Receipt submitted successfully. Admin will verify.',
      'uploadPaymentReceiptTitle': 'Upload Payment Receipt',
      'studentMonthLine': 'Student: {name} ({month})',
      'amountDueLine': 'Amount Due: {amount} ETB',
      'paymentChannelLabel': 'Payment Channel',
      'selectedFileLabel': 'Selected: {name}',
      'tapPickReceiptHint': 'Tap to Pick Receipt Screenshot',
      'tapToChangeImage': 'Tap to change image',
      'chooseSlipFromGallery': 'Choose payment slip or screenshot from gallery',
      'transactionRefLabel': 'Transaction Reference / Notes',
      'submitReceiptAction': 'Submit Receipt',
      'defaultRejectReceiptReason': 'The uploaded screenshot is blurry and the transaction reference number cannot be read. Please re-upload.',
      'paymentRejectedSentMsg': 'Payment rejected and reason sent to {name}.',
      'rejectPaymentReceiptTitle': 'Reject Payment Receipt',
      'specifyRejectionReasonMsg': 'Specify why {name}\'s receipt is rejected. This reason will be shown to the parent.',
      'rejectionReasonRequiredLabel': 'Rejection Reason *',
      'rejectionReasonHint': 'e.g. Blurry screenshot, incorrect amount, missing reference...',
      'confirmRejectionAction': 'Confirm Rejection',
      'failedSendMsg': 'Failed to send message: {error}',
      'micPermissionRequiredMsg': 'Microphone permission is required to record voice notes.',
      'couldNotStartRecordingMsg': 'Could not start recording: {error}',
      'voiceFileUnavailableMsg': 'Voice recording file is no longer available.',
      'voiceExceedsLimitMsg': 'Voice recording exceeds the 25 MB limit.',
      'voiceMessageWithDuration': 'Voice message ({duration})',
      'failedStopRecordingMsg': 'Failed to stop recording: {error}',
      'failedSendVoiceMsg': 'Failed to send voice recording: {error}',
      'voiceUrlUnavailableMsg': 'Voice audio URL is not available.',
      'offlineVoiceNotFoundMsg': 'Offline voice recording file not found.',
      'couldNotAccessVoiceMsg': 'Could not access voice note audio.',
      'errorPlayingAudioMsg': 'Error playing audio: {error}',
      'imageExceedsLimitMsg': 'Image exceeds the 25 MB limit. Please select a smaller file.',
      'failedUploadImageMsg': 'Failed to upload image to cloud storage.',
      'failedAttachImageMsg': 'Failed to attach image: {error}',
      'videoExceedsLimitMsg': 'Video exceeds the 25 MB limit. Please select a shorter clip.',
      'failedUploadVideoMsg': 'Failed to upload video to cloud storage.',
      'failedAttachVideoMsg': 'Failed to attach video: {error}',
      'docExceedsLimitMsg': 'Document exceeds the 25 MB limit. Please select a smaller file.',
      'failedUploadDocMsg': 'Failed to upload document to cloud storage.',
      'failedAttachDocMsg': 'Failed to attach document: {error}',
      'shareAttachmentSubtitle': 'Photos, videos, files, or Quranic reflection',
      'cameraOption': 'Camera',
      'galleryOption': 'Gallery',
      'videoOption': 'Video',
      'ayahQuoteOption': 'Ayah Quote',
      'ayahKahf1810Quote': 'Surah Al-Kahf (18:10): "Our Lord, grant us from Yourself mercy and prepare for us from our affair right guidance."',
      'openInBrowserTooltip': 'Open in browser',
      'failedLoadImagePreview': 'Failed to load image preview',
      'failedDeleteMsg': 'Failed to delete message: {error}',
      'ustazDirectChannel': 'Ustaz Direct Channel',
      'parentDirectChannel': 'Parent Direct Channel',
      'centerChannel': 'Center Channel',
      'directSchoolChannel': 'Direct School Channel',
      'emptyChatPrompt': 'Send a message, document, photo, or voice note to begin.',
      'uploadingAttachmentToCloud': 'Uploading attachment to cloud...',
      'recordingVoiceNoteLabel': 'Recording voice note...',
      'editedTag': 'edited ',
      'viewAction': 'View',
      'videoFileFallback': 'Video File',
      'tapToPlayVideo': 'Tap to play video',
      'couldNotOpenDocUrl': 'Could not open document URL.',
      'tapToViewDownload': 'Tap to view / download',
      'enterUpdatedMsgHint': 'Enter updated message...',
      'failedEditMsg': 'Failed to edit message: {error}',
      'noCirclesCreatedTitle': 'No Classes Created Yet',
      'createFirstCircleDesc': 'Create your first class to assign teachers and enroll students.',
      'createFirstCircleAction': 'Create First Class',
      'deleteCircleTooltip': 'Delete Class',
      'deleteCircleConfirmTitle': 'Delete Class?',
      'deleteCircleConfirmBody': 'Are you sure you want to remove "{name}"?',
      'removedCircleMsg': 'Removed class "{name}".',
      'couldNotDeleteCircleMsg': 'Could not delete class: {error}',
      'ustazNameLabel': 'Ustaz: {name}',
      'defaultCircleSchedule': 'Daily Recitation Session',
      'circleCreatedSuccessMsg': 'Class "{name}" created successfully.',
      'failedCreateCircleMsg': 'Failed to create class: {error}',
      'createStudyCircleTitle': 'Create Class',
      'halaqahNameReqLabel': 'Class Name *',
      'assignTeacherOptionalHint': 'Assign Teacher (Optional)',
      'unassignedAssignLater': 'Unassigned (Assign later)',
      'scheduleFieldLabel': 'Schedule',
      'scheduleHint': 'e.g. Mon-Fri 4:00 PM - 6:00 PM',
      'curriculumFocusLabel': 'Class Notes / Curriculum Focus',
      'curriculumFocusHint': 'e.g. Juz Amma memorization and Makharij revision',
      'createCircleAction': 'Create Class',
      'noActiveCodesTitle': 'No active codes',
      'generateInviteOnboardingDesc': 'Generate a Teacher or Parent invite code above to onboard new members.',
      'activeCodeReadyTitle': 'Active Code Ready',
      'liveInvitationCodesTitle': 'Live Invitation Codes',
      'noInviteCodesGeneratedYet': 'No invitation codes generated yet.',
      'failedGenerateCodeMsg': 'Failed to generate code',
      'teacherRoleTag': 'TEACHER',
      'parentRoleTag': 'PARENT',
      'suspendWord': 'Suspend',
      'activateWord': 'Activate',
      'suspendActivateConfirmTitle': '{action} {name}?',
      'suspendWarningMsg': 'Suspended users will immediately be prevented from signing in and accessing center data.',
      'activateRestoredMsg': 'The user account will be restored and allowed to log in.',
      'failedUpdateUserStatusMsg': 'Failed to update user status: {error}',
      'userSuspendedMsg': '{name} has been suspended.',
      'userReactivatedMsg': '{name} has been reactivated.',
      'removeUserAccountTitle': 'Remove User Account?',
      'removeUserAccountBody': 'Are you sure you want to permanently remove "{name}"? This action cannot be undone.',
      'removePermanentlyAction': 'Remove Permanently',
      'failedRemoveUserMsg': 'Failed to remove user: {error}',
      'failedRemoveUserSimple': 'Failed to remove user.',
      'removedUserFromCenterMsg': 'Removed {name} from center.',
      'createCircleFirstMsg': 'Please create a class first.',
      'assignTeacherTitle': 'Assign {name}',
      'unassignedRemoveFromCircle': 'Unassigned (Remove from Class)',
      'studyCircleHalaqahLabel': 'Class',
      'failedUpdateAssignmentMsg': 'Failed to update class assignment: {error}',
      'profilePhotoUpdatedUserMsg': '{name} profile photo updated.',
      'couldNotUpdatePhotoMsg': 'Could not update photo: {error}',
      'changeRoleForTitle': 'Change Role for {name}',
      'selectPermissionsPrompt': 'Select permissions and access level for this user:',
      'superadminFullControlTitle': 'Superadmin (Full Control)',
      'superadminFullControlDesc': 'Full access including payments, fees, and user role promotion',
      'adminRoleDescTitle': 'Admin (Center Administrator)',
      'adminRoleDescSubtitle': 'Classes, students, attendance, homework (No payment access)',
      'teacherRoleDescTitle': 'Teacher (Ustaz)',
      'teacherRoleDescSubtitle': 'Assigned classes, attendance, and recitation grading',
      'parentRoleDescSubtitle': 'Linked children, weekly reports, and tuition payment',
      'cannotDemoteSelfNote': 'Note: You cannot demote your own active Superadmin account.',
      'failedUpdateRoleMsg': 'Failed to update role: {error}',
      'updateRoleAction': 'Update Role',
      'onlyAdminsManageUsersMsg': 'Only center administrators can manage user accounts.',
      'couldNotLoadUsersTitle': 'Could not load users',
      'noUsersFoundTitle': 'No {role}s found',
      'tryModifyingSearchMsg': 'Try clearing or modifying your search query.',
      'registeredUsersAppearMsg': 'Registered {role}s will appear here.',
      'noContactInfo': 'No contact info',
      'unassignedCircleLabel': 'Unassigned Class',
      'promoteChangeRoleAction': 'Promote / Change Role',
      'assignHalaqahAction': 'Assign Classes',
      'reactivateAccountAction': 'Reactivate Account',
      'suspendAccountAction': 'Suspend Account',
      'noMatchingInviteCodes': 'No matching invite codes',
      'noInviteCodesActive': 'No invitation codes active',
      'generateInviteTopRightHint': 'Generate an invite code from the top right button.',
      'teacherRegistrationLabel': 'Teacher Registration',
      'parentRegistrationLabel': 'Parent Registration',
      'deleteInviteCodeTooltip': 'Delete Invite Code',
      'failedDeleteInviteCodeMsg': 'Failed to delete invite code.',
      'noticesAndActivityTitle': 'Notices & Activity',
      'circularsAndAlertsSubtitle': 'Circulars & alerts',
      'postShortButton': 'Post',
      'noAlertsYetTitle': 'No alerts yet',
      'noAlertsYetDesc': 'Daily attendance updates, weekly reports, and tuition reminders will appear here.',
      'markAllReadAction': 'Mark all read',
      'noNoticesFoundTitle': 'No notices found',
      'noNoticesFilterDesc': 'No center announcements match the selected filter.',
      'openTuitionPaymentsAction': 'Open Tuition & Payments',
      'imageUnavailableLabel': 'Image unavailable',
      'attachedDocumentFallback': 'Attached document',
      'attachedFileSuccessMsg': 'Attached "{name}" successfully.',
      'attachedPhotoSuccessMsg': 'Attached photo "{name}" successfully.',
      'announcementBroadcastedMsg': 'Announcement broadcasted to all users successfully.',
      'broadcastCircularTitle': 'Broadcast Circular',
      'pushNoticeSubtitle': 'Push notice to parents & teachers',
      'circularTitleHeader': 'CIRCULAR TITLE',
      'circularTitleHint': 'e.g. Ramadan Recitation Schedule & Timings',
      'messageContentHeader': 'MESSAGE CONTENT',
      'messageContentHint': 'Write the complete circular text here...',
      'attachmentHeader': 'ATTACHMENT',
      'uploadingAttachmentCloudMsg': 'Uploading attachment to cloud storage...',
      'attachedFileFallback': 'Attached File',
      'readyStatusTag': 'Ready',
      'removeAttachmentTooltip': 'Remove Attachment',
      'attachPhotoAction': 'Attach Photo',
      'attachFileAction': 'Attach File',
      'pinCircularLabel': 'Pin this circular to the top of Home screen',
      'signInFailedMsg': 'Sign in failed.',
      'invalidInviteCodeMsg': 'Invalid invite code.',
      'registrationFailedMsg': 'Registration failed.',
      'kheyrukumSupportTitle': 'Kheyrukum Support',
      'supportAddressSubtitle': 'Addis Ababa, Bethel / Near Bethel Hospital',
      'telegramOfficialLabel': 'Telegram Official',
      'whatsappOfficialLabel': 'WhatsApp Official',
      'directPhoneSupportLabel': 'Direct Phone Support',
      'needAssistancePrompt': 'Need assistance from center administration?',
      'parentEmailHint': 'parent@kheyrukum.com',
      'exampleEmailHint': 'name@example.com',
      'enterRegCodePrompt': 'Enter the registration code provided by center administration.',
      'inviteCodeExampleHint': 'e.g. KHY-TEA-1234',
      'verifiedAsRole': 'Verified as {role}',
      'min6CharsHint': 'Minimum 6 characters',
      'telegramShort': 'Telegram',
      'whatsappShort': 'WhatsApp',
      'contactShort': 'Contact',
      'beneficiaryLabel': 'Beneficiary',
      'payerNameLabel': 'Payer Name',
      'amountShort': 'Amount',
      'monthShort': 'Month',
      'circleParentsGroupName': '{circle} Parents Group',
      'halaqahNameHint': 'e.g. Bilal Class',
      'ustazWillMarkMsg': 'Ustaz will mark attendance during class time.',
      'activityAlertsTab': 'Activity Alerts',
      'announcementsTab': 'Announcements',
      'allNoticesFilter': 'All Notices',
      'attachmentsFilter': 'Attachments',
      'directorRoleShort': 'Director',
      'couldNotReadSelectedFileMsg': 'Could not read selected file from device.',
      'cloudUploadFailedMsg':
          'Cloud upload failed. Please check network connection and try again.',
      'failedSelectFileMsg': 'Failed to select file: {error}',
      'failedPickImageMsg': 'Failed to pick image: {error}',
      'provideTitleAndContentMsg': 'Please provide both title and circular text.',
      'broadcastFailedMsg': 'Broadcast failed. Please check your connection.',
      'unableToConnectCenterServerMsg':
          'Unable to connect to center server. Please try again.',
      'teacherUnassignedCircleMsg': '{name} unassigned from class.',
      'teacherAssignedCircleMsg': '{name} assigned to {circle}.',
      'userPromotedRoleMsg': '{name} promoted to {role} successfully.',
      'failedUploadImageToStorageMsg': 'Failed to upload image to storage.',
      'serverNotConnectedMsg': 'Server not connected.',
      'suspendedTag': 'SUSPENDED',
      'noTeachersFoundTitle': 'No teachers found',
      'noParentsFoundTitle': 'No parents found',
      'noAdminsFoundTitle': 'No admins found',
      'registeredTeachersAppearMsg': 'Registered teachers will appear here.',
      'registeredParentsAppearMsg': 'Registered parents will appear here.',
      'registeredAdminsAppearMsg': 'Registered admins will appear here.',
      'enterCredsMsg': 'Please enter your username/email and password.',
      'suspendedInactiveMsg':
          'Your account is suspended or inactive. Please contact center administration.',
      'enterInviteCodeMsg': 'Please enter your school invite code.',
      'completeAllFieldsMsg': 'Please complete all fields.',
      'passwordMin6Msg': 'Password must be at least 6 characters.',
      'accountCreatedVerifyEmailMsg':
          'Account created! Enter the verification code sent to your email.',
      'verifyEmailOtpTitle': 'Verify Your Email',
      'verifyEmailOtpSubtitle':
          'Enter the 6-digit verification code sent to {email}',
      'verificationCodeLabel': 'Verification Code',
      'verificationCodeHint': '123456',
      'enterValidOtpCodeMsg':
          'Please enter the numeric verification code sent to your email.',
      'verifyCodeCta': 'Verify Code',
      'resendCodeCta': 'Resend Code',
      'resendCodeInSec': 'Resend Code ({seconds}s)',
      'verificationCodeSentMsg':
          'Verification code sent! Please check your email inbox.',
      'backToSignIn': 'Back to Sign In',
      'emailNotVerifiedOtpMsg':
          'Your email is not verified yet. Enter your verification code or tap Resend Code.',
      'waitSecondsCta': 'Wait {seconds}s...',
      'tooManyLoginAttemptsMsg':
          'Too many sign-in attempts from this network. Please wait a moment and try again.',
      'tooManyEmailRequestsMsg':
          'A verification code was recently sent. Please wait before requesting another code.',
      'invalidEmailFormatMsg': 'Please enter a valid email address.',
      'checkSpamFolderTip':
          'Not in your inbox? Check Spam/Junk or tap Resend Code.',
      'emailDeliveryFailedMsg':
          'Could not deliver the verification email right now. Please tap Resend Code in a moment.',
      'invalidOrExpiredOtpMsg':
          'This verification code is invalid or has expired. Tap Resend Code to get a new one.',
      'resetPasswordAdminMsg':
          'Please contact your center administrator or Ustaz to reset your password.',
      'failedUploadVoiceCloudMsg':
          'Failed to upload voice recording to cloud storage.',
      'hijriEraSuffix': 'AH',
      'hijriMonth1': 'Muharram',
      'hijriMonth2': 'Safar',
      'hijriMonth3': 'Rabi al-Awwal',
      'hijriMonth4': 'Rabi al-Thani',
      'hijriMonth5': 'Jumada al-Ula',
      'hijriMonth6': 'Jumada al-Thani',
      'hijriMonth7': 'Rajab',
      'hijriMonth8': 'Shaban',
      'hijriMonth9': 'Ramadan',
      'hijriMonth10': 'Shawwal',
      'hijriMonth11': 'Dhul Qadah',
      'hijriMonth12': 'Dhul Hijjah',
      'assalamuAlaikumUser': 'Assalamu Alaikum, {name}',
      'quranJourneyHeader': 'QURAN JOURNEY',
      'sevenDayStreakLabel': '7-Day Hifz & Attendance',
      'streakDaysCount': '{count}/7 days',
      'homeworkActionShort': 'Homework',
      'absenceActionShort': 'Absence',
      'latestRatingLabel': 'Latest',
      'dayLetterMon': 'M',
      'dayLetterTue': 'T',
      'dayLetterWed': 'W',
      'dayLetterThu': 'T',
      'dayLetterFri': 'F',
      'dayLetterSat': 'S',
      'dayLetterSun': 'S',
      'metricPending': 'Pending',
      'metricReviewed': 'Reviewed',
      'metricTotal': 'Total',
      'newShortButton': 'New',
      'assignFirstHomeworkAction': 'Assign First Homework',
      'startNewChatAction': 'Start New Chat',
      'createInvoiceAction': 'Create Invoice',
      'parentHomeworkCaughtUpTitle': 'All Caught Up',
      'parentHomeworkCaughtUpDesc':
          'MashaAllah, all caught up! New assignments from your Ustaz will appear here.',
      'parentMessagesEmptyDesc':
          'Use the direct buttons above to message your child\'s Ustaz or Center Director.',
      'recitationStudioTitle': 'Quran Recitation Studio',
      'recitationStudioSubtitle':
          'Optional: record a short verse recitation for your Ustaz',
      'tapToRecordRecitation': 'Record Recitation',
      'recordingInProgress': 'Recording recitation...',
      'stopRecordingAction': 'Stop',
      'previewRecitationAction': 'Preview Recitation',
      'reRecordAction': 'Re-record',
      'recitationAttachedBadge': 'Audio Attached',
      'listenToRecitationTitle': 'Student Recitation Recording',
      'ratingMaqbool': 'Maqbool',
      'currencyCode': 'ETB',
      'centerDirectorFallback': 'Center Director',
      'photoPreviewLabel': 'Photo',
      'voicePreviewLabel': 'Voice message',
      'documentPreviewLabel': 'Document',
      'editPaymentChannelsAction': 'Edit Accounts',
      'editPaymentChannelsTitle': 'Edit Center Payment Accounts',
      'paymentChannelsSavedMsg': 'Center payment accounts updated.',
      'saveAccountsAction': 'Save Accounts',
      'rosterSummaryMetrics': '{students} Students • {circles} Classes • {present} Present Today',
      'searchStudentsOrParentsHint': 'Search students or parents...',
      'ageYearsShort': '{age}y',
      'noRecitationLoggedYet': 'No recitation logged yet',
      'logHifzAction': 'Log Hifz',
      'messageParentTooltip': 'Message Parent',
      'studentOverviewTitle': 'Student Overview',
      'latestRecitationLabel': 'Latest Recitation',
      'notMarkedYetLabel': 'Not marked yet',
      'assalamuAlaikumGreeting': 'Assalamu Alaikum,',
      'quickActionBroadcastShort': 'Broadcast notice',
      'quickActionInviteShort': 'New access code',
      'quickActionEnrollShort': 'Enroll student',
      'quickActionClassesShort': 'Manage classes',
      'quickActionIssueBillShort': 'New monthly bill',
      'quickActionNotifyOverdueShort': 'Notify overdue',
      'noParentLinkedLabel': 'No parent linked',
      'linkParentCta': '+ Link Parent',
      'newClassAction': '+ New Class',
      'noMessagesYetPreview': 'No messages yet',
      'manageClassesShort': 'Manage',
      'editChatAction': 'Edit Chat',
      'deleteChatAction': 'Delete Chat',
      'editChatTitle': 'Edit Conversation',
      'chatNameLabel': 'Chat Name',
      'pinChatLabel': 'Pin to top',
      'deleteChatConfirmTitle': 'Delete Conversation?',
      'deleteChatConfirmDesc':
          'This will permanently delete this conversation and all its messages for everyone.',
      'chatUpdatedMsg': 'Conversation updated',
      'chatDeletedMsg': 'Conversation deleted',
      'editAnnouncementAction': 'Edit Announcement',
      'deleteAnnouncementAction': 'Delete Announcement',
      'deleteAnnouncementConfirmTitle': 'Delete Announcement?',
      'deleteAnnouncementConfirmDesc':
          'This announcement will be permanently removed for all users.',
      'announcementUpdatedMsg': 'Announcement updated',
      'announcementDeletedMsg': 'Announcement deleted',
      'saveChanges': 'Save Changes',
      'offlineActionRequiredMsg':
          'Internet connection is required for this action.',
      'actionFailedMsg': 'Action failed. Please try again.',
      'navPayments': 'Payments',
      'homeworkOversightSubtitle': 'Review assignments & student submissions',
      'tuitionOverviewHeader': 'TUITION OVERVIEW',
      'bankAccountsTitle': 'Bank Accounts',
      'sendRemindersShort': 'Send Reminders',
      'issueFeeSubtitle': 'Create monthly tuition',
      'sendRemindersSubtitle': 'Notify due parents',
      'addBankAccountAction': 'Add Bank Account',
      'bankNameLabel': 'Bank / Wallet Name',
      'bankNameHint': 'e.g. Awash Bank, Dashen Bank',
      'accountNumberLabel': 'Account Number',
      'accountNumberHint': 'e.g. 01320012345678',
      'atLeastOneBankRequiredMsg':
          'Add at least one bank with both name and account number.',
      'removeBankTooltip': 'Remove bank',
      'unableToOpenChatMsg': 'Unable to open chat right now. Please try again.',
      'searchParentChatsHint': 'Search messages with Ustaz or Director...',
      'pendingDuesTitle': 'Pending Dues ({count})',
      'tapInvoiceToPayHint': 'Tap an invoice to select it for payment',
      'selectedForPaymentTag': 'Selected',
      'copiedShortAction': 'Copied',
      'juzSurahProgressCount': 'Surah {current}/{total}',
      'todayShortLabel': 'Today',
      'unableToSendMessageMsg': 'Could not send message. Please try again.',
      'navAttendance': 'Attendance',
      'ethMonth1': 'Meskerem',
      'ethMonth2': 'Tikimt',
      'ethMonth3': 'Hidar',
      'ethMonth4': 'Tahsas',
      'ethMonth5': 'Tir',
      'ethMonth6': 'Yekatit',
      'ethMonth7': 'Megabit',
      'ethMonth8': 'Miazia',
      'ethMonth9': 'Ginbot',
      'ethMonth10': 'Sene',
      'ethMonth11': 'Hamle',
      'ethMonth12': 'Nehase',
      'ethMonth13': 'Pagume',
      'ethEraSuffix': 'EC',
      'gregorianCalendarLabel': 'Gregorian',
      'ethiopianCalendarLabel': 'Ethiopian',
      'monthLabel': 'Month',
      'yearLabel': 'Year',
      'dayLabel': 'Day',
      'dueDateShortLabel': 'Due Date',
      'enrollmentStartDateLabel': 'Starting Date',
      'amountEtbLabel': 'Monthly Fee (ETB)',
      'sponsorshipStatusTitle': 'Sponsorship & Fee Tier',
      'sponsorshipTierLabel': 'Tuition Tier',
      'regularTuitionLabel': 'Regular Fee',
      'partialSponsorshipLabel': 'Partial Sponsor',
      'fullSponsorshipLabel': 'Full Sponsor',
      'fullSponsorshipExplain': 'Fully sponsored students have 0 ETB tuition due and payment prompts are hidden for parents.',
      'sponsoredStudentBannerDesc': 'This student is fully sponsored. No monthly payment or receipt upload is required.',
      'partialPayableSuffix': 'Net Due (Partial Sponsor)',
      'partialSponsorshipBreakdown': 'Full {base} • Sponsored -{sponsored}',
      'includesRegistrationBadge': 'Incl. Reg. Fee {fee}',
      'sponsoredCoverageLabel': 'Sponsored Amount (ETB)',
      'includeRegistrationFeeLabel': 'Include Registration Fee (New Student)',
      'registrationFeeAmountLabel': 'Registration Fee (ETB)',
      'registrationFeeShortTag': 'Reg. Fee',
      'parentPaysNetLabel': 'Parent Pays Net',
      'saveSponsorshipAction': 'Save Sponsorship',
      'studentMarkedSponsoredMsg': '{name} marked as fully sponsored.',
      'invalidPartialSponsorError': 'Sponsored amount must be greater than 0 and less than the base fee.',
      'teacherAttendanceHeader': 'TEACHER SHIFT ATTENDANCE',
      'teacherAttendanceTitle': 'Teacher Attendance',
      'teacherAttendanceSubtitle': 'Approve daily check-ins & view reports',
      'teacherAttendanceLoggedMsg': 'Attendance check-in submitted for approval.',
      'teacherAttendanceReviewedMsg': '{name} marked {status}.',
      'teacherAttendanceStatus_pending': 'Pending',
      'teacherAttendanceStatus_present': 'Present',
      'teacherAttendanceStatus_late': 'Late',
      'teacherAttendanceStatus_absent': 'Absent',
      'teacherAttendanceStatus_excused': 'Excused',
      'teacherAttendanceStatus_rejected': 'Rejected',
      'pendingApprovalShort': 'Pending Review',
      'todayShiftsTitle': 'Today\'s Shifts',
      'addAfternoonShiftAction': 'Check In Afternoon',
      'recordsCountMeta': '{count} records',
      'noTeacherAttendanceYetTitle': 'No Check-Ins Recorded',
      'noTeacherAttendanceYetDesc': 'Your daily Morning and Afternoon shift check-ins will appear here once submitted.',
      'noAdminTeacherAttendanceDesc': 'No teacher attendance logs found for this date and filter.',
      'afternoonShiftLabel': 'Afternoon',
      'morningShiftLabel': 'Morning',
      'allShiftsLabel': 'All Shifts',
      'shiftLabel': 'Shift',
      'checkedInAtTime': 'Checked in {time}',
      'logAttendanceAction': 'Check In Now',
      'teacherClassesCountTag': '{count} Classes',
      'dailyReviewTab': 'Daily Review',
      'reportsTab': 'Reports',
      'weeklyReportTab': 'Weekly',
      'monthlyReportTab': 'Monthly',
      'notCheckedInSectionTitle': 'Not Checked In Yet',
      'attendanceRateShort': 'Attendance Rate',
      'avgCheckInMeta': 'Avg {time} • M: {m} • A: {a}',
      'editClassTitle': 'Edit Class',
      'saveChangesAction': 'Save Changes',
      'classUpdatedSuccessMsg': 'Class updated successfully.',
      'selectClassesPrompt': 'Select one or more classes for this teacher:',
      'studentBackgroundSection': 'Student Origin & Education',
      'studentCityLabel': 'City / Town',
      'studentCityHint': 'e.g. Addis Ababa',
      'studentWoredaLabel': 'Woreda / Sub-city',
      'studentWoredaHint': 'e.g. Woreda 04',
      'educationStatusLabel': 'Education Status',
      'educationStatusHint': 'e.g. Grade 5, High School, Full-time Hifz',
      'eduPresetKg': 'KG',
      'eduPresetElementary': 'Elementary (1-8)',
      'eduPresetMiddle': 'Grade 5-8',
      'eduPresetHighSchool': 'High School',
      'eduPresetUniversity': 'University',
      'eduPresetFullTimeHifz': 'Full-time Hifz',
      'notSpecifiedLabel': 'Not specified',
      'juzNumber': 'Juz {juz}',
      'logHifzDialogTitle': 'Log Hifz — {name}',
      'hifzSessionTypeLabel': 'Recitation Session Type',
      'hifzTypeSabaq': 'Sabaq (New)',
      'hifzTypeSabqi': 'Sabqi (Recent)',
      'hifzTypeManzil': 'Manzil (Review)',
      'mistakesCountLabel': 'Mistakes',
      'tajweedNotesOptionalLabel': 'Tajweed Notes (Optional)',
      'tajweedNotesHint': 'e.g. Smooth Makharij, review Madd rules',
      'hifzLoggedSuccessMsg': 'Hifz log recorded for {name}.',
      'failedLogHifzMsg': 'Could not save Hifz log: {error}',
      'ayahRangeSummary': 'Ayah {from}-{to}',
      'mistakesBadgeCount': '{count} Mistakes',
      'fullStudentReportTitle': 'Student Status Report',
      'viewFullReportAction': 'Full Report',
      'studentProfileBackgroundTitle': 'Student Background & Enrollment',
      'hifzLogTab': 'Hifz Log',
      'hifzSessionsCountLabel': 'Hifz Logs',
      'noHifzLogsYetTitle': 'No Hifz Logs Yet',
      'noHifzLogsYetDesc': 'Daily Sabaq, Sabqi, and Manzil sessions logged by teachers will appear here.',
      'noWeeklyReportsYetDesc': 'No weekly progress reports have been submitted for this student yet.',
      'last7DaysFilter': 'Last 7 Days',
      'last30DaysFilter': 'Last 30 Days',
      'allTimeFilter': 'All Time',
      'markedByTeacherMeta': 'Recorded by {name}',
      'totalMistakesMeta': '{count} total mistakes',
    },

    // =========================================================================
    // ARABIC (العربية) - RTL
    // =========================================================================
    'ar': {
      // General & Common
      'appName': 'مركز خيركم لتحفيظ القرآن',
      'greeting': 'السلام عليكم ورحمة الله',
      'save': 'حفظ',
      'cancel': 'إلغاء',
      'delete': 'حذف',
      'confirm': 'تأكيد',
      'close': 'إغلاق',
      'retry': 'إعادة المحاولة',
      'search': 'بحث',
      'live': 'مباشر',
      'all': 'الكل',
      'pending': 'قيد الانتظار',
      'submitted': 'تم التقديم',
      'approved': 'معتمد',
      'rejected': 'مرفوض',
      'overdue': 'متأخر',
      'none': 'لا يوجد',
      'viewAll': 'عرض الكل',
      'post': '+ نشر',
      'optional': 'اختياري',
      'submit': 'إرسال',
      'create': 'إنشاء',
      'edit': 'تعديل',
      'update': 'تحديث',
      'loading': 'جارٍ التحميل...',
      'copiedToClipboard': 'تم النسخ إلى الحافظة.',
      'yes': 'نعم',
      'no': 'لا',
      'today': 'اليوم',
      'yesterday': 'أمس',
      'now': 'الآن',

      // Navigation Bar
      'navHome': 'الرئيسية',
      'navCircles': 'الفصول',
      'navMessages': 'الرسائل',
      'navResources': 'الواجبات',
      'navHomework': 'الواجبات',
      'navMore': 'المزيد',

      // Roles
      'roleSuperadmin': 'المشرف العام',
      'roleAdmin': 'مدير المركز',
      'roleTeacher': 'أستاذ',
      'roleParent': 'ولي أمر',
      'roleStudent': 'طالب',

      // Auth & Splash
      'welcomeBack': 'مرحباً بعودتك',
      'signInToAccount': 'تسجيل الدخول إلى بوابة خيركم',
      'createAccount': 'إنشاء حساب جديد',
      'haveInviteCode': 'هل لديك رمز دعوة؟',
      'signIn': 'تسجيل الدخول',
      'signUp': 'إنشاء الحساب',
      'email': 'البريد الإلكتروني',
      'password': 'كلمة المرور',
      'forgotPassword': 'نسيت كلمة المرور؟',
      'resetPassword': 'استعادة كلمة المرور',
      'enterEmailAndPassword': 'يرجى إدخال البريد الإلكتروني وكلمة المرور.',
      'invitationCode': 'رمز الدعوة',
      'joinWithCode': 'تفعيل الحساب',
      'loadingPortal': 'جارٍ تجهيز البوابة...',

      // Dashboard
      'academyOverview': 'نظرة عامة على المركز',
      'quickActions': 'إجراءات سريعة',
      'schoolAnnouncements': 'إعلانات المركز',
      'officialCirculars': 'التعاميم الرسمية والمواعيد',
      'studentsCount': 'الطلاب',
      'circlesCount': 'الفصول',
      'ustazsCount': 'المعلمون',
      'postNotice': 'نشر إعلان',
      'inviteCodes': 'رموز الدعوة',
      'addStudent': 'إضافة طالب',
      'studyCircles': 'الفصول',
      'centerManagement': 'إدارة المركز',
      'dailyHifzSummary': 'ملخص الحفظ والحضور اليومي',

      // Student Enrollment
      'enrollStudent': 'تسجيل طالب جديد',
      'studentFullName': 'اسم الطالب الكامل',
      'studentAge': 'عمر الطالب (بالسنوات) *',
      'studentPhoto': 'الصورة الشخصية (اختياري)',
      'assignedCircle': 'الفصل المسند',
      'parentLinkage': 'ربط حساب ولي الأمر',
      'startingMilestone': 'بداية مرحلة الحفظ',
      'juzLabel': 'الجزء (1-30)',
      'surahLabel': 'السورة (1-114)',
      'parentEmailOptional': 'البريد الإلكتروني لولي الأمر (اختياري)',

      // User Management
      'userManagement': 'إدارة المستخدمين',
      'teachersTab': 'المعلمون',
      'parentsTab': 'أولياء الأمور',
      'adminsTab': 'المسؤولون',
      'invitesTab': 'الدعوات',
      'promoteUser': 'ترقية / تعديل الدور',
      'suspendUser': 'تعليق الحساب',
      'reactivateUser': 'تنشيط الحساب',
      'removeUser': 'حذف المستخدم',
      'updatePhoto': 'تعديل الصورة',
      'activeStatus': 'نشط',
      'suspendedStatus': 'معلّق',

      // Fees & Payments
      'tuitionAndFees': 'الرسوم الدراسية والاشتراكات',
      'issueFee': 'إصدار رسوم',
      'feeStartDate': 'تاريخ بدء الرسوم',
      'feeAmount': 'مبلغ الرسوم',
      'feeMonth': 'شهر الرسوم',
      'monthlyFeeReminder': 'تذكير الرسوم الشهرية',
      'uploadReceipt': 'إرفاق الإيصال',
      'receiptProof': 'إيصال التحويل البنكي',
      'verifyReceipt': 'التحقق من الإيصال',
      'approvePayment': 'اعتماد الدفع',
      'rejectPayment': 'رفض الدفع',
      'accessRestrictedFees':
          'سجلات الرسوم المالية مقتصرة حصرياً على المشرف العام وأولياء الأمور.',
      'sendMonthlyReminders': 'إرسال تذكيرات شهرية',
      'allPayments': 'الكل',
      'pendingReview': 'قيد المراجعة',
      'collectedTotal': 'المحصّل',
      'markAsPaid': 'تسجيل الدفع نقداً',
      'accountNumber': 'رقم الحساب',
      'schoolPaymentDetails': 'بيانات التحويل البنكي للمركز',

      // Messaging & Chat
      'messagesSubtitleAdmin': 'محادثات مباشرة مع المعلمين وأولياء الأمور',
      'messagesSubtitleTeacher': 'أولياء أمور الفصل والمعلمون وإدارة المركز',
      'messagesSubtitleParent': 'قنوات تواصل مباشرة مع الأستاذ والإدارة',
      'searchChatsHint': 'ابحث في المحادثات أو أولياء الأمور أو الفصول...',
      'ustazDirect': 'أستاذ الطالب',
      'directorDirect': 'مدير المركز',
      'classParents': 'أولياء أمور الفصل',
      'allContacts': 'جميع جهات الاتصال',
      'noConversationsYet': 'لا توجد محادثات بعد',
      'noChatsMatching': 'لم يتم العثور على محادثات',
      'startNewChat': 'بدء محادثة جديدة',
      'clearSearch': 'مسح البحث',
      'loadingConversations': 'جارٍ تحميل المحادثات...',
      'couldNotLoadMessages': 'تعذر تحميل الرسائل',
      'newChat': 'محادثة جديدة',
      'chooseContactSubtitle': 'اختر جهة اتصال معتمدة من المركز',
      'filterContactsHint': 'تصفية بالاسم أو البريد أو الدور...',
      'noContactsAvailable': 'لا توجد جهات اتصال متاحة',
      'writeMessageHint': 'اكتب رسالة...',
      'holdMicHint': 'اضغط مطولاً على زر الميكروفون لتسجيل رسالة صوتية.',
      'deleteMessage': 'حذف الرسالة',
      'deleteMessageConfirm':
          'سيتم حذف هذه الرسالة للجميع في هذه المحادثة.',
      'editMessage': 'تعديل الرسالة',
      'copyMessageText': 'نسخ نص الرسالة',
      'shareAttachment': 'مشاركة مرفق',
      'voiceMessage': 'رسالة صوتية',
      'photoAttachment': 'صورة',
      'documentAttachment': 'مستند',

      // Students, Attendance & Homework
      'studentRoster': 'سجل الطلاب',
      'dailyAttendance': 'الحضور اليومي',
      'present': 'حاضر',
      'lateStatus': 'متأخر',
      'absent': 'غائب',
      'excused': 'بعذر',
      'weeklyReport': 'التقرير الأسبوعي',
      'weeklyReports': 'التقارير الأسبوعية',
      'requestExcuse': 'طلب عذر غياب',
      'submitExcuse': 'إرسال العذر',
      'approveAndExcuse': 'قبول العذر',
      'decline': 'رفض',
      'markAllPresent': 'تحضير الجميع',
      'sabaq': 'السبق (الدرس الجديد)',
      'sabqi': 'السبقي (المراجعة القريبة)',
      'manzil': 'المنزل (المراجعة البعيدة)',
      'tajweedEvaluation': 'تقييم التجويد',
      'assignedHomework': 'واجبات القرآن والتجويد',
      'assignHomework': 'تعيين واجب قرآني',
      'practiceAtHome': 'التدريب المنزلي',
      'confirmPractice': 'تأكيد التدريب',
      'endorseSubmission': 'اعتماد المراجعة',
      'submitEndorsement': 'إرسال التقييم',
      'createHalaqahCircle': 'إنشاء فصل',
      'manageCircles': 'إدارة الفصول',

      // Announcements & Invites
      'schoolCirculars': 'تعميمات وإعلانات المركز',
      'postAnnouncement': 'نشر إعلان جديد',
      'targetAudience': 'الفئة المستهدفة',
      'everyone': 'الجميع',
      'teachersOnly': 'المعلمون فقط',
      'parentsOnly': 'أولياء الأمور فقط',
      'urgentNotice': 'تحديد كإعلان عاجل',
      'generateInviteCode': 'إنشاء رمز دعوة',
      'selectRole': 'اختر الدور المستهدف',

      // Settings & Account Management
      'portalSettings': 'إعدادات البوابة',
      'portalSettingsSubtitle': 'المظهر واللغة وأمان الحساب',
      'appearance': 'المظهر والسمة',
      'language': 'اللغة / Language / ቋንቋ',
      'warmSanctuary': 'الوضع الفاتح',
      'emeraldNight': 'الوضع الداكن',
      'systemTheme': 'النظام',
      'daylightIvory': 'فاتح دائماً',
      'midnightPine': 'داكن دائماً',
      'systemAuto': 'تلقائي حسب الجهاز',
      'accountAndSecurity': 'الحساب والأمان',
      'editProfile': 'تعديل الملف',
      'editNameAndPhone': 'تعديل الاسم ورقم الهاتف',
      'fullName': 'الاسم الكامل',
      'phoneOptional': 'رقم الهاتف (اختياري)',
      'emailAddress': 'البريد الإلكتروني',
      'changePassword': 'تغيير كلمة المرور',
      'newPassword': 'كلمة المرور الجديدة',
      'confirmPassword': 'تأكيد كلمة المرور الجديدة',
      'passwordsDoNotMatch': 'كلمتا المرور غير متطابقتين.',
      'passwordTooShort': 'يجب أن تتكون كلمة المرور من 6 أحرف على الأقل.',
      'passwordUpdated': 'تم تحديث كلمة المرور بنجاح.',
      'profileUpdated': 'تم تحديث بيانات الملف الشخصي.',
      'profilePhotoUpdated': 'تم تحديث الصورة الشخصية بنجاح.',
      'profilePhotoRemoved': 'تمت إزالة الصورة الشخصية.',
      'chooseFromGallery': 'اختيار من المعرض',
      'takePhoto': 'التقاط صورة',
      'removePhoto': 'إزالة الصورة',
      'notifications': 'الإشعارات ومعلومات التطبيق',
      'notificationsEnabled': 'إشعارات الدفع مفعّلة',
      'notificationsDisabled': 'الإشعارات معطّلة',
      'enableNotifications': 'تفعيل التنبيهات',
      'aboutApp': 'بوابة خيركم',
      'appVersion': 'الإصدار 2.0 • نسخة الإنتاج',
      'signOut': 'تسجيل الخروج',
      'signOutConfirm': 'هل أنت متأكد من رغبتك في تسجيل الخروج من حسابك؟',

      // Offline-First & Auto-Sync
      'offlineModeViewingSaved': 'وضع عدم الاتصال — عرض البيانات المحفوظة',
      'offlinePendingChanges': 'تغييرات محفوظة محلياً',
      'offlineWillSync': 'ستتم المزامنة تلقائياً',
      'syncingPendingChanges': 'جارٍ مزامنة التغييرات المعلقة...',
      'failedSyncTapToReview': 'تغييرات تعذرت مزامنتها — اضغط للمراجعة',
      'allChangesSynced': 'تمت مزامنة جميع التغييرات',
      'syncAndOfflineStorage': 'المزامنة والتخزين دون اتصال',
      'syncQueueSubtitle': 'العمليات والوسائط المعلقة للمزامنة',
      'syncNow': 'مزامنة الآن',
      'retryAll': 'إعادة المحاولة للكل',
      'discard': 'تجاهل',
      'noPendingChanges': 'لا توجد تغييرات معلقة',
      'allCaughtUpMessage':
          'جميع سجلات الحضور والتقارير والرسائل والإيصالات متزامنة مع السحابة.',
      'lastSynced': 'آخر مزامنة',
      'neverSynced': 'لم تتم المزامنة بعد في هذه الجلسة',
      'statusOnline': 'متصل',
      'statusOffline': 'غير متصل',
      'internetRequiredAction': 'يلزم الاتصال بالإنترنت لتنفيذ هذا الإجراء.',
      'signOutUnsyncedWarning':
          'لديك تغييرات غير متزامنة ستفقد نهائياً إذا سجلت الخروج قبل إعادة الاتصال بالإنترنت.',
      'savedOfflineQueued':
          'تم الحفظ دون اتصال — ستتم المزامنة تلقائياً عند توفر الإنترنت.',
      'syncingStatus': 'جارٍ المزامنة',
      'openStatus': 'غير مسجل',
      'currentJuzMetric': 'الجزء الحالي',
      'ayahMetric': 'الآية',
      'ayahValueLabel': 'آية {ayah}',
      'receiptAttachedInspect': 'تم إرفاق صورة الإيصال • اضغط للفحص',
      'studentGender': 'الجنس',
      'male': 'ذكر',
      'female': 'أنثى',
      'editStudent': 'تعديل بيانات الطالب',
      'studentEnrolledMsg': 'تم تسجيل الطالب "{name}" بنجاح.',
      'studentUpdatedMsg': 'تم تحديث بيانات "{name}" بنجاح.',
      'enrollmentFailedMsg': 'تعذر تسجيل الطالب: {error}',
      'updateFailedMsg': 'تعذر التحديث: {error}',
      'noHalaqahsYetMsg': 'لا توجد فصول بعد. أنشئ فصلاً أولاً.',
      'parentFallbackWithValue': '{name} ({contact})',
      'portalTagline': 'بوابة التعاون القرآني بين أولياء الأمور والمعلمين',
      'roleGroup': 'مجموعة',
      'userFallback': 'مستخدم',
      'administratorTitle': 'المدير',
      'centerDirectorTitle': 'مدير المركز',
      'centerAdministrationTitle': 'إدارة المركز',
      'assignedUstazTitle': 'الأستاذ المسؤول',
      'studyCircleFallback': 'فصل دراسي',
      'accessRestrictedTitle': 'الوصول مقيد',
      'sessionPermissionsUnverified': 'تعذر التحقق من صلاحيات جلستك.',
      'unknownError': 'خطأ غير معروف',
      'unableToConnectServer': 'تعذر الاتصال بالخادم.',
      'justNow': 'الآن',
      'minutesAgo': 'منذ {count} د',
      'minutesShort': '{count}د',
      'hoursAgo': 'منذ {count} س',
      'amLabel': 'ص',
      'pmLabel': 'م',
      'reminderTag': 'تذكير',
      'noticeTag': 'تنبيه',
      'timeForPrayerDefault': 'حان وقت الصلاة',
      'prayerReminderBodyDefault': 'خذ لحظة هادئة لذكر الله.',
      'adhanPrayerReminderTitle': 'تذكير الأذان والصلاة',
      'understood': 'فهمت',
      'savingProgress': 'جارٍ الحفظ...',
      'submittingProgress': 'جارٍ الإرسال...',
      'assigningProgress': 'جارٍ التكليف...',
      'changeAction': 'تغيير',
      'copyAction': 'نسخ',
      'copyCodeTooltip': 'نسخ الرمز',
      'copiedCodeMsg': 'تم نسخ "{code}" إلى الحافظة.',
      'copiedLabelMsg': 'تم نسخ {label} إلى الحافظة.',
      'activeTag': 'نشط',
      'usedTag': 'مستخدم',
      'activeLabel': 'نشط',
      'reviewAction': 'مراجعة',
      'juzOf30': 'الجزء {juz} من 30',
      'juzShort': 'الجزء {juz}',
      'juzSurahAyahSummary': 'الجزء {juz} • {surah}، آية {ayah}',
      'languageEnglishLabel': 'الإنجليزية',
      'languageArabicLabel': 'العربية',
      'languageAmharicLabel': 'الأمهرية',
      'studentCountOne': 'طالب واحد مسجل',
      'studentCountMany': '{count} طلاب مسجلين',
      'ustazStudentsMeta': 'الأستاذ: {name} • {countLabel}',
      'dailyCurriculumDesc': 'المنهج اليومي: السَّبَق (الحفظ الجديد)، السَّبْقي (المراجعة القريبة)، والمنزل (المراجعة التراكمية). سجّل الحضور اليومي وأطلع أولياء الأمور.',
      'classRosterHeader': 'قائمة طلاب الفصل',
      'noStudentsCurrentlyAssigned': 'لا يوجد طلاب مسجلون حالياً.',
      'manageUsersSubtitle': 'إدارة المعلمين وأولياء الأمور وتوزيع الفصول والصلاحيات',
      'manageCirclesSubtitle': 'إنشاء الفصول وتعيين الأساتذة وعرض التسجيل',
      'generateInvitesSubtitle': 'إنشاء رموز تسجيل للمعلمين وأولياء الأمور',
      'rosterAndCurriculumMeta': '{circle} • القائمة والمنهج',
      'broadcastNoticesSubtitle': 'إرسال تعاميم وإعلانات لأولياء الأمور والمعلمين',
      'parentFeesSubtitle': 'رفع إيصالات التحويل ومتابعة حالة الرسوم الشهرية',
      'adminFeesSubtitle': 'إصدار الرسوم الشهرية والتحقق من الإيصالات وتنبيهات التأخر',
      'centerSetupTitle': 'إعداد المركز',
      'completeOnboardingSubtitle': 'أكمل خطوات الإعداد لتشغيل جميع الفصول',
      'stepsOf3': '{count} من 3',
      'checklistStep1': 'إنشاء فصل دراسي',
      'checklistStep2': 'إنشاء رمز دعوة للأستاذ',
      'checklistStep3': 'تسجيل أول طالب',
      'createFirstHalaqahAction': 'إنشاء أول فصل',
      'generateTeacherCodeAction': 'إنشاء رمز دعوة للمعلم',
      'enrollFirstStudentAction': 'تسجيل أول طالب',
      'assignedStudyCircleHeader': 'الفصل المسند',
      'studentsBadgeLabel': '{count} طلاب',
      'studentBadgeOne': 'طالب واحد',
      'todaysAttendanceLabel': 'حضور اليوم',
      'markedProgressLabel': '{marked} / {total} مسجل',
      'pendingExcusesNoticeOne': 'طلب عذر غياب واحد بانتظار المراجعة',
      'pendingExcusesNoticeMany': '{count} طلبات أعذار غياب بانتظار المراجعة',
      'takeAttendanceAction': 'تسجيل الحضور',
      'homeworkLabel': 'الواجبات',
      'familyLearningHubHeader': 'مركز متابعة الأسرة',
      'welcomeParentFallback': 'مرحباً بولي الأمر',
      'enrolledCountBadge': '{count} مسجل',
      'todayAttBadge': 'اليوم: {status}',
      'noChildrenLinkedBanner': 'لم يتم ربط أي أبناء بحسابك بعد. يرجى التواصل مع إدارة المركز.',
      'learningProgressAction': 'تقدم الحفظ',
      'noAnnouncementsTitle': 'لا توجد إعلانات بعد',
      'noAnnouncementsDesc': 'ستظهر التعاميم الرسمية وإعلانات المركز هنا فور نشرها.',
      'pinnedTag': 'مثبت',
      'centerNoticeTag': 'إعلان المركز',
      'attachmentFallback': 'مرفق',
      'tapToOpenConvo': 'اضغط لفتح المحادثة',
      'messageClassParentTitle': 'مراسلة ولي أمر بالفصل',
      'selectParentFromCircle': 'اختر ولي أمر من فصل {circle}',
      'noStudentsInClassTitle': 'لا يوجد طلاب في الفصل',
      'noStudentsInCircleMsg': 'لا يوجد طلاب مسجلون في فصلك حالياً.',
      'noLinkedParentMsg': 'لا يملك الطالب {name} حساب ولي أمر مرتبطاً بعد.',
      'couldNotOpenChatMsg': 'تعذر فتح المحادثة: {error}',
      'couldNotStartChatMsg': 'تعذر بدء المحادثة: {error}',
      'adminMessagingHubTitle': 'مركز مراسلة الإدارة',
      'adminMessagingHubSubtitle': 'ابدأ محادثة مباشرة أو مجموعة فصل',
      'messageTeacherOrParent': 'مراسلة معلم أو ولي أمر',
      'browseActiveContacts': 'استعراض جميع المعلمين وأولياء الأمور النشطين',
      'studyCircleParentsGroupFallback': 'مجموعة أولياء أمور الفصل',
      'failedToCreateGroupMsg': 'تعذر إنشاء المجموعة: {error}',
      'createParentGroupTitle': 'إنشاء مجموعة أولياء أمور الفصل',
      'createParentGroupSubtitle': 'مناقشة جماعية مع أولياء أمور الفصل',
      'studentContactMeta': 'الطالب: {name} • {phone}',
      'tajweedAndRecitationHeader': 'التجويد والتلاوة',
      'assignSurahGoalsHint': 'حدّد أهداف السور وأحكام التجويد لفصلك، وراجع تدريبات المنزل المسجلة من أولياء الأمور.',
      'noHomeworkFoundTitle': 'لا توجد واجبات منزلية',
      'noHomeworkForCircleMsg': 'لم تُسند واجبات لفصل {circle} بعد. اضغط "{action}" لتحديد أول هدف تلاوة.',
      'practicedAtHomeCount': 'تدرب {completed} من أصل {total} في المنزل',
      'noStudentsInHalaqahTitle': 'لا يوجد طلاب في الفصل',
      'noEnrolledStudentsHalaqahMsg': 'لم يتم العثور على طلاب مسجلين في هذا الفصل.',
      'reviewedStatus': 'تمت المراجعة',
      'practicedStatus': 'تم التدريب',
      'needsPracticeStatus': 'بحاجة للتدريب',
      'homeRepetitionsLine': 'تكرار المنزل: {count} مرات مع ولي الأمر',
      'parentNoteQuote': 'ملاحظة ولي الأمر: "{note}"',
      'ratingExcellent': 'ممتاز',
      'ratingVeryGood': 'جيد جداً',
      'ratingGood': 'جيد',
      'ratingNeedsRevision': 'يحتاج مراجعة',
      'ratingFeedbackLine': 'التقييم: {rating} • "{feedback}"',
      'submissionEndorsedMsg': 'تم اعتماد تمرين {name}.',
      'homeworkAssignedMsg': 'تم تكليف الواجب المنزلي بنجاح.',
      'noLinkedChildrenTitle': 'لا يوجد أبناء مرتبطون',
      'noLinkedChildrenDesc': 'لا يوجد أبناء مرتبطون بحسابك حالياً. تواصل مع إدارة المركز لتسجيل أبنائك.',
      'tasksCountBadge': '{count} واجبات',
      'noHomeworkAssignedTitle': 'لا توجد واجبات مكلفة',
      'ustazNoHomeworkYetMsg': 'لم يرسل الأستاذ واجبات لفصل {name} بعد.',
      'surahAyahRange': '{surah} (الآيات {from}–{to})',
      'surahAyahWithTeacher': '{surah} (الآيات {from}–{to}) • الأستاذ: {teacher}',
      'dueDateLabel': 'تاريخ التسليم: {date}',
      'completedRepetitionsLine': 'مكتمل: قُرئ {count} مرات في المنزل',
      'yourNoteQuote': 'ملاحظتك: "{note}"',
      'ustazGradeLine': 'تقييم الأستاذ: {rating}',
      'feedbackQuote': 'التوجيه: "{feedback}"',
      'markedPracticedMsg': 'تم تسجيل التدريب للطالب {name} وإشعار الأستاذ.',
      'totalAssignmentsMeta': 'إجمالي {count} واجبات عبر جميع الفصول',
      'noHomeworkRecordedTitle': 'لا توجد واجبات مسجلة',
      'teachersNoHomeworkYetMsg': 'لم يضف المعلمون أي واجبات منزلية في الفصول بعد.',
      'defaultEndorseFeedback': 'ما شاء الله تلاوة ممتازة مع تجويد واضح.',
      'gradePracticeTitle': 'تقييم تدريب {name}',
      'recitationRatingLabel': 'تقييم التلاوة',
      'ustazFeedbackLabel': 'ملاحظات وتوجيه الأستاذ',
      'ustazFeedbackHint': 'أدخل توجيهاً لولي الأمر والطالب...',
      'failedEndorseMsg': 'تعذر إرسال التقييم: {error}',
      'defaultHomeworkTitle': 'حفظ سورة وتجويدها',
      'defaultTajweedFocus': 'أحكام الغنة والإخفاء',
      'defaultHomeworkInstructions': 'اتلُ كل آية 3 مرات على الأقل مع مراعاة المد والغنة الصحيحين.',
      'circlePrefixLabel': 'الفصل: {circle}',
      'assignmentTitleLabel': 'عنوان الواجب',
      'assignmentTitleHint': 'مثال: تدريب سورة الملك',
      'surahNameLabel': 'اسم السورة',
      'fromAyahLabel': 'من الآية',
      'toAyahLabel': 'إلى الآية',
      'tajweedFocusLabel': 'حكم التجويد المستهدف',
      'tajweedFocusHint': 'مثال: القلقلة، الغنة، المد',
      'instructionsParentsStudentsLabel': 'إرشادات لأولياء الأمور والطلاب',
      'changeDateAction': 'تغيير التاريخ',
      'failedAssignHomeworkMsg': 'تعذر تكليف الواجب: {error}',
      'defaultPracticeNote': 'تمت التلاوة بسلاسة مع ولي الأمر.',
      'practiceForStudentTitle': 'تدريب {name}',
      'repetitionsQuestion': 'كم مرة تلا ابنك في المنزل؟',
      'repetitionsCountLabel': '{count} مرات تكرار',
      'parentNotesOptionalLabel': 'ملاحظات ولي الأمر (اختياري)',
      'parentNotesHint': 'مثال: قرأ بسلاسة، احتاج مساعدة في الآية 7...',
      'failedSavePracticeMsg': 'تعذر حفظ التدريب: {error}',
      'assignedClassHeader': 'الفصل المسند',
      'allPresentSuccessMsg': 'تم تسجيل حضور جميع طلاب الفصل وإشعار أولياء الأمور.',
      'failedMarkAttendanceMsg': 'تعذر تسجيل الحضور: {error}',
      'allPresentAction': 'حضور الجميع',
      'pendingAbsenceExcusesTitle': 'أعذار الغياب المعلقة ({count})',
      'submittedByParentsSubtitle': 'مقدمة من أولياء الأمور للمراجعة',
      'reasonLabelValue': 'السبب: {reason}',
      'absenceExcuseApprovedMsg': 'تم قبول عذر غياب {name}.',
      'failedApproveRequestMsg': 'تعذر قبول الطلب: {error}',
      'failedDeclineRequestMsg': 'تعذر رفض الطلب: {error}',
      'classAttendanceSheetTitle': 'كشف حضور الفصل',
      'classAttendanceSheetSubtitle': 'اضغط لتسجيل حالة الحضور؛ يتم إشعار أولياء الأمور تلقائياً.',
      'noStudentsInThisCircleTitle': 'لا يوجد طلاب مسجلون في هذا الفصل',
      'studentsAssignedByAdminMsg': 'سيظهر هنا الطلاب المعينون من الإدارة لفصل {circle}.',
      'attendanceForDateLabel': 'حضور يوم {date}',
      'todayDateParens': 'اليوم ({date})',
      'messageParentAction': 'مراسلة ولي الأمر',
      'attendanceHistoryTitle': 'سجل الحضور',
      'studentMarkedStatusMsg': 'تم تسجيل {name}: {status} وإشعار ولي الأمر.',
      'failedSaveAttendanceMsg': 'تعذر حفظ الحضور: {error}',
      'noChildrenLinkedTitle': 'لا يوجد أبناء مرتبطون',
      'whenAdminEnrollsChildMsg': 'عند تسجيل أبنائك وربطهم بحسابك من الإدارة، سيظهر تقدمهم في الحفظ والحضور هنا.',
      'myEnrolledChildrenHeader': 'أبنائي المسجلون ({count})',
      'messageUstazAction': 'مراسلة الأستاذ',
      'quranMemorizationProgressTitle': 'تقدم حفظ القرآن الكريم',
      'unrecordedStatus': 'غير مسجل',
      'declinedStatus': 'مرفوض',
      'excuseReasonLine': 'العذر: {reason}',
      'noAttendanceLoggedTitle': 'لا يوجد سجل حضور بعد',
      'dailyAttendanceAppearHereMsg': 'ستظهر سجلات الحضور اليومية المسجلة من الأستاذ هنا.',
      'weeklyQuranProgressReportsTitle': 'تقارير التقدم القرآني الأسبوعية',
      'sabaqSabqiManzilSubtitle': 'تقييمات السَّبَق والسَّبْقي والمنزل والتجويد',
      'noWeeklyReportsTitle': 'لا توجد تقارير أسبوعية بعد',
      'weeklyReportsAppearHereMsg': 'ستظهر تقارير الحفظ والتجويد الأسبوعية هنا فور نشرها.',
      'parentContactLine': 'ولي الأمر: {name}{contact}',
      'removeStudentConfirmTitle': 'حذف {name}؟',
      'removeStudentConfirmBody': 'سيؤدي هذا إلى حذف هذا الطالب وسجلاته المرتبطة نهائياً من القائمة.',
      'removeAction': 'حذف',
      'removedStudentMsg': 'تم حذف {name} من القائمة.',
      'failedRemoveStudentPermsMsg': 'تعذر حذف الطالب. يرجى التحقق من الصلاحيات.',
      'failedRemoveStudentMsg': 'تعذر حذف الطالب: {error}',
      'removeStudentMenuLabel': 'حذف الطالب',
      'attendanceShortTab': 'الحضور',
      'reportShortTab': 'التقرير',
      'messageShortAction': 'مراسلة',
      'attendanceLogTitle': 'سجل حضور: {name}',
      'noAttendanceRecordedYet': 'لم يُسجل حضور بعد.',
      'attendanceRecordedNotifyMsg': 'تم تسجيل الحضور وإشعار ولي الأمر {name}.',
      'weeklyReportPostedNotifyMsg': 'تم إرسال التقرير الأسبوعي وإشعار ولي الأمر {name}.',
      'defaultAttendedOnTime': 'حضر الفصل في الوقت المحدد',
      'weekOfDateLabel': 'أسبوع {date}',
      'ustazNotesQuote': 'ملاحظات الأستاذ: "{notes}"',
      'absenceExcuseSubmittedMsg': 'تم إرسال عذر الغياب للطالب {name} وإشعار الأستاذ.',
      'reasonMedical': 'مرض أو عذر صحي',
      'reasonFamilyEmergency': 'ظرف عائلي طارئ',
      'reasonSchoolExam': 'اختبار مدرسي',
      'reasonTravel': 'سفر أو خارج المدينة',
      'reasonPersonal': 'سبب شخصي',
      'editRemarksTitle': 'تعديل الملاحظات: {name}',
      'teacherRemarksLabel': 'ملاحظات المعلم',
      'failedSaveNoteMsg': 'تعذر حفظ الملاحظة: {error}',
      'saveNoteAction': 'حفظ الملاحظة',
      'dailyAttendanceTitle': 'الحضور اليومي: {name}',
      'statusFieldLabel': 'الحالة',
      'teacherRemarksShortLabel': 'ملاحظات الأستاذ',
      'saveAndNotifyAction': 'حفظ وإشعار',
      'defaultSabaqSample': 'سورة الملك (1-15)',
      'defaultSabqiSample': 'سورة القلم (1-20)',
      'defaultManzilSample': 'مراجعة الجزء 29',
      'defaultReportRemarks': 'أداء مستمر ومتقن لمخارج الحروف.',
      'weeklyReportTitle': 'التقرير الأسبوعي: {name}',
      'sabaqNewLessonLabel': 'السَّبَق (الدرس الجديد)',
      'sabqiRecentRevisionLabel': 'السَّبْقي (المراجعة القريبة)',
      'manzilRetentionLabel': 'المنزل (التثبيت العام)',
      'ustazEvaluationNotesLabel': 'ملاحظات تقييم الأستاذ',
      'failedSubmitReportMsg': 'تعذر إرسال التقرير: {error}',
      'submitAndNotifyAction': 'إرسال وإشعار',
      'defaultExcuseNote': 'يشعر بتوعك ويحتاج للراحة في المنزل.',
      'requestExcuseTitle': 'طلب عذر غياب: {name}',
      'dateLineLabel': 'التاريخ: {date}',
      'reasonForAbsenceLabel': 'سبب الغياب',
      'parentExplanationLabel': 'توضيح ولي الأمر',
      'parentExplanationHint': 'أدخل تفاصيل العذر للأستاذ...',
      'failedSubmitExcuseMsg': 'تعذر إرسال العذر: {error}',
      'cbeBankName': 'البنك التجاري الإثيوبي',
      'telebirrAccountLabel': 'حساب تيلي بر',
      'cbeMobileBanking': 'الخدمات المصرفية عبر البنك التجاري',
      'telebirrMobile': 'تيلي بر',
      'cashDepositLabel': 'إيداع نقدي',
      'cashSlipLabel': 'إيصال نقدي',
      'paymentVerificationRejectedTitle': 'تم رفض التحقق من الدفع',
      'reuploadValidReceiptAction': 'إعادة رفع إيصال صحيح',
      'monthlyTuitionHeader': 'الرسوم الشهرية',
      'studentLineLabel': 'الطالب: {name}',
      'perMonthlyFeeSuffix': '/ رسوم شهرية',
      'verifiedApprovedByLine': 'تم التحقق والاعتماد بواسطة {name}.',
      'receiptUploadedVerifyingMsg': 'تم رفع الإيصال. تتحقق الإدارة من عملية الدفع.',
      'uploadReceiptScreenshotAction': 'رفع صورة إيصال الدفع',
      'noTuitionDueTitle': 'لا توجد رسوم مستحقة حالياً',
      'noTuitionDueDesc': 'عندما تصدر الإدارة رسوم الدراسة الشهرية لطالبك، ستظهر الفواتير هنا.',
      'paymentHistoryCount': 'سجل المدفوعات ({count})',
      'toReviewTab': 'للمراجعة',
      'receiptsAwaitingReviewTitle': 'إيصالات بانتظار المراجعة ({count})',
      'actionRequiredTag': 'مطلوب إجراء',
      'overdueAccountsTitle': 'حسابات متأخرة ({count})',
      'pastDueTag': 'متأخر السداد',
      'tuitionRecordsTitle': 'سجلات الرسوم ({count})',
      'plusIssueTuition': '+ إصدار رسوم',
      'noTuitionIssuedTitle': 'لم تصدر رسوم دراسية بعد',
      'noTuitionIssuedDesc': 'أصدر الرسوم الشهرية للطلاب المسجلين ليتمكن أولياء الأمور من الدفع ورفع الإيصالات.',
      'issueFirstTuitionAction': 'إصدار أول رسوم شهرية',
      'parentEmailLine': 'ولي الأمر: {name} ({email})',
      'overdueUpperTag': 'متأخر',
      'overdueAlertDispatchedMsg': 'تم إرسال تنبيه التأخر إلى {name}.',
      'sendAlertAction': 'إرسال تنبيه',
      'paymentApprovedForMsg': 'تم اعتماد الدفع للطالب {name}.',
      'rejectAction': 'رفض',
      'approveAction': 'اعتماد',
      'amountLineLabel': 'المبلغ: {amount} بر',
      'viewReceiptAction': 'عرض الإيصال',
      'rejectionReasonQuote': 'سبب الرفض: "{reason}"',
      'noStudentsEnrolledAlertTitle': 'لا يوجد طلاب مسجلون',
      'addOneStudentBeforeTuitionMsg': 'يرجى إضافة طالب واحد على الأقل في تبويب الفصول قبل إصدار الرسوم.',
      'receiptInspectorTitle': 'فحص الإيصال',
      'couldNotLoadReceiptImage': 'تعذر تحميل صورة الإيصال',
      'tapToZoomHint': 'اضغط للتكبير',
      'paymentSummaryHeader': 'ملخص الدفع',
      'rejectWithReasonAction': 'رفض مع ذكر السبب',
      'receiptImageTitle': 'صورة الإيصال',
      'enterTuitionMonthError': 'يرجى إدخال شهر الرسوم الدراسية.',
      'enterValidTuitionAmountError': 'يرجى إدخال مبلغ صحيح أكبر من صفر.',
      'tuitionIssuedForMsg': 'تم إصدار الرسوم للطالب {name}.',
      'defaultReceiptNote': 'تم السداد عبر التطبيق البنكي.',
      'receiptSubmittedSuccessMsg': 'تم رفع الإيصال بنجاح. ستتحقق الإدارة منه.',
      'uploadPaymentReceiptTitle': 'رفع إيصال الدفع',
      'studentMonthLine': 'الطالب: {name} ({month})',
      'amountDueLine': 'المبلغ المستحق: {amount} بر',
      'paymentChannelLabel': 'طريقة الدفع',
      'selectedFileLabel': 'المحدد: {name}',
      'tapPickReceiptHint': 'اضغط لاختيار صورة الإيصال',
      'tapToChangeImage': 'اضغط لتغيير الصورة',
      'chooseSlipFromGallery': 'اختر إيصال التحويل من المعرض',
      'transactionRefLabel': 'رقم المرجع / الملاحظات',
      'submitReceiptAction': 'إرسال الإيصال',
      'defaultRejectReceiptReason': 'الصورة المرفوعة غير واضحة ولا يمكن قراءة رقم المرجع. يرجى إعادة الرفع.',
      'paymentRejectedSentMsg': 'تم رفض الدفع وإرسال السبب إلى {name}.',
      'rejectPaymentReceiptTitle': 'رفض إيصال الدفع',
      'specifyRejectionReasonMsg': 'اذكر سبب رفض إيصال {name} ليظهر لولي الأمر.',
      'rejectionReasonRequiredLabel': 'سبب الرفض *',
      'rejectionReasonHint': 'مثال: صورة غير واضحة، مبلغ غير مطابق، رقم مرجع مفقود...',
      'confirmRejectionAction': 'تأكيد الرفض',
      'failedSendMsg': 'تعذر إرسال الرسالة: {error}',
      'micPermissionRequiredMsg': 'مطلوب إذن الميكروفون لتسجيل الرسائل الصوتية.',
      'couldNotStartRecordingMsg': 'تعذر بدء التسجيل: {error}',
      'voiceFileUnavailableMsg': 'ملف التسجيل الصوتي لم يعد متوفراً.',
      'voiceExceedsLimitMsg': 'يتجاوز التسجيل الصوتي الحد المسموح 25 ميجابايت.',
      'voiceMessageWithDuration': 'رسالة صوتية ({duration})',
      'failedStopRecordingMsg': 'تعذر إيقاف التسجيل: {error}',
      'failedSendVoiceMsg': 'تعذر إرسال التسجيل الصوتي: {error}',
      'voiceUrlUnavailableMsg': 'رابط التسجيل الصوتي غير متوفر.',
      'offlineVoiceNotFoundMsg': 'ملف التسجيل الصوتي غير موجود محلياً.',
      'couldNotAccessVoiceMsg': 'تعذر تشغيل الرسالة الصوتية.',
      'errorPlayingAudioMsg': 'خطأ أثناء تشغيل الصوت: {error}',
      'imageExceedsLimitMsg': 'يتجاوز حجم الصورة 25 ميجابايت. يرجى اختيار صورة أصغر.',
      'failedUploadImageMsg': 'تعذر رفع الصورة إلى التخزين السحابي.',
      'failedAttachImageMsg': 'تعذر إرفاق الصورة: {error}',
      'videoExceedsLimitMsg': 'يتجاوز حجم الفيديو 25 ميجابايت. يرجى اختيار مقطع أقصر.',
      'failedUploadVideoMsg': 'تعذر رفع الفيديو إلى التخزين السحابي.',
      'failedAttachVideoMsg': 'تعذر إرفاق الفيديو: {error}',
      'docExceedsLimitMsg': 'يتجاوز حجم المستند 25 ميجابايت. يرجى اختيار ملف أصغر.',
      'failedUploadDocMsg': 'تعذر رفع المستند إلى التخزين السحابي.',
      'failedAttachDocMsg': 'تعذر إرفاق المستند: {error}',
      'shareAttachmentSubtitle': 'صور أو فيديو أو ملفات أو آية قرآنية',
      'cameraOption': 'الكاميرا',
      'galleryOption': 'المعرض',
      'videoOption': 'فيديو',
      'ayahQuoteOption': 'اقتباس آية',
      'ayahKahf1810Quote': 'سورة الكهف (18:10): ﴿رَبَّنَا آتِنَا مِن لَّدُنكَ رَحْمَةً وَهَيِّئْ لَنَا مِنْ أَمْرِنَا رَشَدًا﴾',
      'openInBrowserTooltip': 'فتح في المتصفح',
      'failedLoadImagePreview': 'تعذر تحميل معاينة الصورة',
      'failedDeleteMsg': 'تعذر حذف الرسالة: {error}',
      'ustazDirectChannel': 'قناة الأستاذ المباشرة',
      'parentDirectChannel': 'قناة ولي الأمر المباشرة',
      'centerChannel': 'قناة المركز',
      'directSchoolChannel': 'قناة المركز المباشرة',
      'emptyChatPrompt': 'أرسل رسالة أو مستنداً أو صورة أو تسجيلاً صوتياً للبدء.',
      'uploadingAttachmentToCloud': 'جارٍ رفع المرفق إلى السحابة...',
      'recordingVoiceNoteLabel': 'جارٍ تسجيل رسالة صوتية...',
      'editedTag': 'معدّلة ',
      'viewAction': 'عرض',
      'videoFileFallback': 'ملف فيديو',
      'tapToPlayVideo': 'اضغط لتشغيل الفيديو',
      'couldNotOpenDocUrl': 'تعذر فتح رابط المستند.',
      'tapToViewDownload': 'اضغط للعرض أو التنزيل',
      'enterUpdatedMsgHint': 'أدخل الرسالة المعدلة...',
      'failedEditMsg': 'تعذر تعديل الرسالة: {error}',
      'noCirclesCreatedTitle': 'لم تُنشأ فصول بعد',
      'createFirstCircleDesc': 'أنشئ أول فصل دراسي لتعيين المعلمين وتسجيل الطلاب.',
      'createFirstCircleAction': 'إنشاء أول فصل',
      'deleteCircleTooltip': 'حذف الفصل',
      'deleteCircleConfirmTitle': 'حذف الفصل؟',
      'deleteCircleConfirmBody': 'هل أنت متأكد من حذف "{name}"؟',
      'removedCircleMsg': 'تم حذف فصل "{name}".',
      'couldNotDeleteCircleMsg': 'تعذر حذف الفصل: {error}',
      'ustazNameLabel': 'الأستاذ: {name}',
      'defaultCircleSchedule': 'جلسة تلاوة يومية',
      'circleCreatedSuccessMsg': 'تم إنشاء فصل "{name}" بنجاح.',
      'failedCreateCircleMsg': 'تعذر إنشاء الفصل: {error}',
      'createStudyCircleTitle': 'إنشاء فصل دراسي',
      'halaqahNameReqLabel': 'اسم الفصل *',
      'assignTeacherOptionalHint': 'تعيين أستاذ (اختياري)',
      'unassignedAssignLater': 'غير معيّن (تعيين لاحقاً)',
      'scheduleFieldLabel': 'الجدول الزمني',
      'scheduleHint': 'مثال: الإثنين - الجمعة 4:00 - 6:00 مساءً',
      'curriculumFocusLabel': 'ملاحظات الفصل / المنهج',
      'curriculumFocusHint': 'مثال: حفظ جزء عم ومراجعة المخارج',
      'createCircleAction': 'إنشاء الفصل',
      'noActiveCodesTitle': 'لا توجد رموز نشطة',
      'generateInviteOnboardingDesc': 'أنشئ رمز دعوة لمعلم أو ولي أمر أعلاه لإضافة أعضاء جدد.',
      'activeCodeReadyTitle': 'الرمز النشط جاهز',
      'liveInvitationCodesTitle': 'رموز الدعوة المباشرة',
      'noInviteCodesGeneratedYet': 'لم يتم إنشاء رموز دعوة بعد.',
      'failedGenerateCodeMsg': 'تعذر إنشاء الرمز',
      'teacherRoleTag': 'أستاذ',
      'parentRoleTag': 'ولي أمر',
      'suspendWord': 'إيقاف',
      'activateWord': 'تفعيل',
      'suspendActivateConfirmTitle': '{action} {name}؟',
      'suspendWarningMsg': 'سيُمنع المستخدمون الموقوفون فوراً من تسجيل الدخول والوصول لبيانات المركز.',
      'activateRestoredMsg': 'ستُستعاد صلاحية الحساب ويُسمح له بتسجيل الدخول.',
      'failedUpdateUserStatusMsg': 'تعذر تحديث حالة المستخدم: {error}',
      'userSuspendedMsg': 'تم إيقاف حساب {name}.',
      'userReactivatedMsg': 'تم تفعيل حساب {name}.',
      'removeUserAccountTitle': 'حذف حساب المستخدم؟',
      'removeUserAccountBody': 'هل أنت متأكد من حذف "{name}" نهائياً؟ لا يمكن التراجع عن هذا الإجراء.',
      'removePermanentlyAction': 'حذف نهائي',
      'failedRemoveUserMsg': 'تعذر حذف المستخدم: {error}',
      'failedRemoveUserSimple': 'تعذر حذف المستخدم.',
      'removedUserFromCenterMsg': 'تم حذف {name} من المركز.',
      'createCircleFirstMsg': 'يرجى إنشاء فصل دراسي أولاً.',
      'assignTeacherTitle': 'تعيين {name}',
      'unassignedRemoveFromCircle': 'غير معيّن (إزالة من الفصل)',
      'studyCircleHalaqahLabel': 'الفصل الدراسي',
      'failedUpdateAssignmentMsg': 'تعذر تحديث تعيين الفصل: {error}',
      'profilePhotoUpdatedUserMsg': 'تم تحديث صورة {name}.',
      'couldNotUpdatePhotoMsg': 'تعذر تحديث الصورة: {error}',
      'changeRoleForTitle': 'تغيير صلاحية {name}',
      'selectPermissionsPrompt': 'اختر الصلاحيات ومستوى الوصول لهذا المستخدم:',
      'superadminFullControlTitle': 'المشرف العام (تحكم كامل)',
      'superadminFullControlDesc': 'صلاحية كاملة تشمل المدفوعات والرسوم وترقية أدوار المستخدمين',
      'adminRoleDescTitle': 'مدير المركز',
      'adminRoleDescSubtitle': 'الفصول والطلاب والحضور والواجبات (دون صلاحية المدفوعات)',
      'teacherRoleDescTitle': 'معلم (أستاذ)',
      'teacherRoleDescSubtitle': 'الفصول المسندة والحضور وتقييم التلاوة',
      'parentRoleDescSubtitle': 'الأبناء المرتبطون والتقارير الأسبوعية ودفع الرسوم',
      'cannotDemoteSelfNote': 'ملاحظة: لا يمكنك تخفيض صلاحية حسابك النشط كمشرف عام.',
      'failedUpdateRoleMsg': 'تعذر تحديث الصلاحية: {error}',
      'updateRoleAction': 'تحديث الصلاحية',
      'onlyAdminsManageUsersMsg': 'يمكن لمديري المركز فقط إدارة حسابات المستخدمين.',
      'couldNotLoadUsersTitle': 'تعذر تحميل المستخدمين',
      'noUsersFoundTitle': 'لم يتم العثور على {role}',
      'tryModifyingSearchMsg': 'جرّب مسح أو تعديل عبارة البحث.',
      'registeredUsersAppearMsg': 'سيظهر المسجلون كـ {role} هنا.',
      'noContactInfo': 'لا توجد معلومات تواصل',
      'unassignedCircleLabel': 'فصل غير محدد',
      'promoteChangeRoleAction': 'ترقية / تغيير الصلاحية',
      'assignHalaqahAction': 'تعيين الفصول',
      'reactivateAccountAction': 'إعادة تفعيل الحساب',
      'suspendAccountAction': 'إيقاف الحساب',
      'noMatchingInviteCodes': 'لا توجد رموز دعوة مطابقة',
      'noInviteCodesActive': 'لا توجد رموز دعوة نشطة',
      'generateInviteTopRightHint': 'أنشئ رمز دعوة من الزر في الأعلى.',
      'teacherRegistrationLabel': 'تسجيل أستاذ',
      'parentRegistrationLabel': 'تسجيل ولي أمر',
      'deleteInviteCodeTooltip': 'حذف رمز الدعوة',
      'failedDeleteInviteCodeMsg': 'تعذر حذف رمز الدعوة.',
      'noticesAndActivityTitle': 'الإعلانات والتنبيهات',
      'circularsAndAlertsSubtitle': 'التعاميم والتنبيهات',
      'postShortButton': 'نشر',
      'noAlertsYetTitle': 'لا توجد تنبيهات بعد',
      'noAlertsYetDesc': 'ستظهر هنا تحديثات الحضور اليومي والتقارير الأسبوعية وتنبيهات الرسوم.',
      'markAllReadAction': 'تحديد الكل كمقروء',
      'noNoticesFoundTitle': 'لم يتم العثور على إعلانات',
      'noNoticesFilterDesc': 'لا توجد إعلانات تطابق عامل التصفية المحدد.',
      'openTuitionPaymentsAction': 'فتح الرسوم والمدفوعات',
      'imageUnavailableLabel': 'الصورة غير متوفرة',
      'attachedDocumentFallback': 'مستند مرفق',
      'attachedFileSuccessMsg': 'تم إرفاق "{name}" بنجاح.',
      'attachedPhotoSuccessMsg': 'تم إرفاق الصورة "{name}" بنجاح.',
      'announcementBroadcastedMsg': 'تم بث الإعلان لجميع المستخدمين بنجاح.',
      'broadcastCircularTitle': 'بث تعميم رسمي',
      'pushNoticeSubtitle': 'إرسال إشعار لأولياء الأمور والمعلمين',
      'circularTitleHeader': 'عنوان التعميم',
      'circularTitleHint': 'مثال: جدول ومواعيد التلاوة في رمضان',
      'messageContentHeader': 'محتوى الرسالة',
      'messageContentHint': 'اكتب نص التعميم الكامل هنا...',
      'attachmentHeader': 'المرفق',
      'uploadingAttachmentCloudMsg': 'جارٍ رفع المرفق إلى التخزين السحابي...',
      'attachedFileFallback': 'ملف مرفق',
      'readyStatusTag': 'جاهز',
      'removeAttachmentTooltip': 'إزالة المرفق',
      'attachPhotoAction': 'إرفاق صورة',
      'attachFileAction': 'إرفاق ملف',
      'pinCircularLabel': 'تثبيت هذا التعميم أعلى الشاشة الرئيسية',
      'signInFailedMsg': 'فشل تسجيل الدخول.',
      'invalidInviteCodeMsg': 'رمز الدعوة غير صالح.',
      'registrationFailedMsg': 'فشل إنشاء الحساب.',
      'kheyrukumSupportTitle': 'دعم مركز خيركم',
      'supportAddressSubtitle': 'أديس أبابا، بيتيل / قرب مستشفى بيتيل',
      'telegramOfficialLabel': 'تيليجرام الرسمي',
      'whatsappOfficialLabel': 'واتساب الرسمي',
      'directPhoneSupportLabel': 'الدعم الهاتفي المباشر',
      'needAssistancePrompt': 'هل تحتاج مساعدة من إدارة المركز؟',
      'parentEmailHint': 'parent@kheyrukum.com',
      'exampleEmailHint': 'name@example.com',
      'enterRegCodePrompt': 'أدخل رمز التسجيل المقدم من إدارة المركز.',
      'inviteCodeExampleHint': 'مثال: KHY-TEA-1234',
      'verifiedAsRole': 'تم التحقق كـ {role}',
      'min6CharsHint': '6 أحرف على الأقل',
      'telegramShort': 'تيليجرام',
      'whatsappShort': 'واتساب',
      'contactShort': 'تواصل',
      'beneficiaryLabel': 'المستفيد',
      'payerNameLabel': 'اسم الدافع',
      'amountShort': 'المبلغ',
      'monthShort': 'الشهر',
      'circleParentsGroupName': 'مجموعة أولياء أمور {circle}',
      'halaqahNameHint': 'مثال: فصل بلال',
      'ustazWillMarkMsg': 'سيسجل الأستاذ الحضور أثناء وقت الفصل.',
      'activityAlertsTab': 'تنبيهات النشاط',
      'announcementsTab': 'الإعلانات',
      'allNoticesFilter': 'جميع الإشعارات',
      'attachmentsFilter': 'المرفقات',
      'directorRoleShort': 'المدير',
      'couldNotReadSelectedFileMsg': 'تعذر قراءة الملف المحدد من الجهاز.',
      'cloudUploadFailedMsg':
          'فشل الرفع السحابي. يُرجى التحقق من الاتصال بالشبكة والمحاولة مجدداً.',
      'failedSelectFileMsg': 'تعذر اختيار الملف: {error}',
      'failedPickImageMsg': 'تعذر اختيار الصورة: {error}',
      'provideTitleAndContentMsg': 'يُرجى إدخال العنوان ونص التعميم معاً.',
      'broadcastFailedMsg': 'فشل البث. يُرجى التحقق من اتصالك.',
      'unableToConnectCenterServerMsg':
          'تعذر الاتصال بخادم المركز. يُرجى المحاولة مجدداً.',
      'teacherUnassignedCircleMsg': 'تم إلغاء تعيين {name} من الفصل.',
      'teacherAssignedCircleMsg': 'تم تعيين {name} في {circle}.',
      'userPromotedRoleMsg': 'تمت ترقية {name} إلى {role} بنجاح.',
      'failedUploadImageToStorageMsg': 'تعذر رفع الصورة إلى التخزين.',
      'serverNotConnectedMsg': 'الخادم غير متصل.',
      'suspendedTag': 'موقوف',
      'noTeachersFoundTitle': 'لم يتم العثور على معلمين',
      'noParentsFoundTitle': 'لم يتم العثور على أولياء أمور',
      'noAdminsFoundTitle': 'لم يتم العثور على مديرين',
      'registeredTeachersAppearMsg': 'سيظهر المعلمون المسجلون هنا.',
      'registeredParentsAppearMsg': 'سيظهر أولياء الأمور المسجلون هنا.',
      'registeredAdminsAppearMsg': 'سيظهر المديرون المسجلون هنا.',
      'enterCredsMsg':
          'يُرجى إدخال اسم المستخدم أو البريد الإلكتروني وكلمة المرور.',
      'suspendedInactiveMsg':
          'تم إيقاف حسابك أو تعطيله. يُرجى التواصل مع إدارة المركز.',
      'enterInviteCodeMsg': 'يُرجى إدخال رمز دعوة المدرسة.',
      'completeAllFieldsMsg': 'يُرجى إكمال جميع الحقول.',
      'passwordMin6Msg': 'يجب أن تتكون كلمة المرور من 6 أحرف على الأقل.',
      'accountCreatedVerifyEmailMsg':
          'تم إنشاء الحساب! أدخل رمز التحقق المرسل إلى بريدك الإلكتروني.',
      'verifyEmailOtpTitle': 'تحقق من بريدك الإلكتروني',
      'verifyEmailOtpSubtitle':
          'أدخل رمز التحقق المكون من 6 أرقام المرسل إلى {email}',
      'verificationCodeLabel': 'رمز التحقق',
      'verificationCodeHint': '123456',
      'enterValidOtpCodeMsg':
          'يُرجى إدخال رمز التحقق الرقمي المرسل إلى بريدك الإلكتروني.',
      'verifyCodeCta': 'تأكيد الرمز',
      'resendCodeCta': 'إعادة إرسال الرمز',
      'resendCodeInSec': 'إعادة الإرسال ({seconds}ث)',
      'verificationCodeSentMsg':
          'تم إرسال رمز التحقق! يُرجى فحص صندوق الوارد.',
      'backToSignIn': 'العودة لتسجيل الدخول',
      'emailNotVerifiedOtpMsg':
          'لم يتم تأكيد بريدك الإلكتروني بعد. أدخل رمز التحقق أو اضغط على إعادة إرسال الرمز.',
      'waitSecondsCta': 'انتظر {seconds}ث...',
      'tooManyLoginAttemptsMsg':
          'تمت محاولات تسجيل دخول كثيرة من هذه الشبكة. يُرجى الانتظار قليلاً ثم المحاولة مجدداً.',
      'tooManyEmailRequestsMsg':
          'تم إرسال رمز تحقق مؤخراً. يُرجى الانتظار قبل طلب رمز جديد.',
      'invalidEmailFormatMsg': 'يُرجى إدخال عنوان بريد إلكتروني صحيح.',
      'checkSpamFolderTip':
          'لم تصلك الرسالة؟ افحص مجلد الرسائل غير المرغوب فيها أو اضغط إعادة إرسال الرمز.',
      'emailDeliveryFailedMsg':
          'تعذّر إرسال بريد التحقق حالياً. يُرجى الضغط على إعادة إرسال الرمز بعد لحظة.',
      'invalidOrExpiredOtpMsg':
          'رمز التحقق غير صالح أو منتهي الصلاحية. اضغط على إعادة إرسال الرمز للحصول على رمز جديد.',
      'resetPasswordAdminMsg':
          'يُرجى التواصل مع مدير المركز أو الأستاذ لإعادة تعيين كلمة المرور.',
      'failedUploadVoiceCloudMsg':
          'تعذر رفع التسجيل الصوتي إلى التخزين السحابي.',
      'hijriEraSuffix': 'هـ',
      'hijriMonth1': 'محرم',
      'hijriMonth2': 'صفر',
      'hijriMonth3': 'ربيع الأول',
      'hijriMonth4': 'ربيع الآخر',
      'hijriMonth5': 'جمادى الأولى',
      'hijriMonth6': 'جمادى الآخرة',
      'hijriMonth7': 'رجب',
      'hijriMonth8': 'شعبان',
      'hijriMonth9': 'رمضان',
      'hijriMonth10': 'شوال',
      'hijriMonth11': 'ذو القعدة',
      'hijriMonth12': 'ذو الحجة',
      'assalamuAlaikumUser': 'السلام عليكم، {name}',
      'quranJourneyHeader': 'رحلة القرآن',
      'sevenDayStreakLabel': 'مواظبة 7 أيام',
      'streakDaysCount': '{count}/7 أيام',
      'homeworkActionShort': 'الواجبات',
      'absenceActionShort': 'الغياب',
      'latestRatingLabel': 'التقييم',
      'dayLetterMon': 'ن',
      'dayLetterTue': 'ث',
      'dayLetterWed': 'ر',
      'dayLetterThu': 'خ',
      'dayLetterFri': 'ج',
      'dayLetterSat': 'س',
      'dayLetterSun': 'ح',
      'metricPending': 'قيد الانتظار',
      'metricReviewed': 'تمت المراجعة',
      'metricTotal': 'الإجمالي',
      'newShortButton': 'جديد',
      'assignFirstHomeworkAction': 'تعيين أول واجب',
      'startNewChatAction': 'بدء محادثة جديدة',
      'createInvoiceAction': 'إنشاء فاتورة',
      'parentHomeworkCaughtUpTitle': 'لا توجد واجبات معلّقة',
      'parentHomeworkCaughtUpDesc':
          'ما شاء الله! أنجزتم كل الواجبات. ستظهر المهام الجديدة من أستاذكم هنا.',
      'parentMessagesEmptyDesc':
          'استخدم الأزرار أعلاه لمراسلة أستاذ ابنك أو مدير المركز مباشرة.',
      'recitationStudioTitle': 'استوديو التلاوة القرآنية',
      'recitationStudioSubtitle': 'اختياري: سجّل تلاوة قصيرة ليسمعها الأستاذ',
      'tapToRecordRecitation': 'تسجيل التلاوة',
      'recordingInProgress': 'جارٍ تسجيل التلاوة...',
      'stopRecordingAction': 'إيقاف',
      'previewRecitationAction': 'معاينة التلاوة',
      'reRecordAction': 'إعادة التسجيل',
      'recitationAttachedBadge': 'تلاوة مرفقة',
      'listenToRecitationTitle': 'تسجيل تلاوة الطالب',
      'ratingMaqbool': 'مقبول',
      'currencyCode': 'بر',
      'centerDirectorFallback': 'مدير المركز',
      'photoPreviewLabel': 'صورة',
      'voicePreviewLabel': 'رسالة صوتية',
      'documentPreviewLabel': 'مستند',
      'editPaymentChannelsAction': 'تعديل الحسابات',
      'editPaymentChannelsTitle': 'تعديل حسابات الدفع للمركز',
      'paymentChannelsSavedMsg': 'تم تحديث حسابات الدفع للمركز.',
      'saveAccountsAction': 'حفظ الحسابات',
      'rosterSummaryMetrics': '{students} طالب • {circles} فصول • {present} حاضر اليوم',
      'searchStudentsOrParentsHint': 'ابحث عن طالب أو ولي أمر...',
      'ageYearsShort': '{age} سنة',
      'noRecitationLoggedYet': 'لم يتم تسجيل تلاوة بعد',
      'logHifzAction': 'تسجيل الحفظ',
      'messageParentTooltip': 'مراسلة ولي الأمر',
      'studentOverviewTitle': 'ملف الطالب',
      'latestRecitationLabel': 'آخر تلاوة',
      'notMarkedYetLabel': 'لم يُسجّل بعد',
      'assalamuAlaikumGreeting': 'السلام عليكم،',
      'quickActionBroadcastShort': 'نشر إعلان',
      'quickActionInviteShort': 'رمز دخول جديد',
      'quickActionEnrollShort': 'تسجيل طالب',
      'quickActionClassesShort': 'إدارة الفصول',
      'quickActionIssueBillShort': 'فاتورة شهرية',
      'quickActionNotifyOverdueShort': 'تنبيه المتأخرين',
      'noParentLinkedLabel': 'لا يوجد ولي أمر مرتبط',
      'linkParentCta': '+ ربط ولي أمر',
      'newClassAction': '+ فصل جديد',
      'noMessagesYetPreview': 'لا توجد رسائل بعد',
      'manageClassesShort': 'إدارة',
      'editChatAction': 'تعديل المحادثة',
      'deleteChatAction': 'حذف المحادثة',
      'editChatTitle': 'تعديل المحادثة',
      'chatNameLabel': 'اسم المحادثة',
      'pinChatLabel': 'تثبيت في الأعلى',
      'deleteChatConfirmTitle': 'حذف المحادثة؟',
      'deleteChatConfirmDesc':
          'سيؤدي هذا إلى حذف هذه المحادثة وجميع رسائلها نهائياً للجميع.',
      'chatUpdatedMsg': 'تم تحديث المحادثة',
      'chatDeletedMsg': 'تم حذف المحادثة',
      'editAnnouncementAction': 'تعديل الإعلان',
      'deleteAnnouncementAction': 'حذف الإعلان',
      'deleteAnnouncementConfirmTitle': 'حذف الإعلان؟',
      'deleteAnnouncementConfirmDesc':
          'سيتم حذف هذا الإعلان نهائياً لجميع المستخدمين.',
      'announcementUpdatedMsg': 'تم تحديث الإعلان',
      'announcementDeletedMsg': 'تم حذف الإعلان',
      'saveChanges': 'حفظ التغييرات',
      'offlineActionRequiredMsg': 'يلزم الاتصال بالإنترنت لتنفيذ هذا الإجراء.',
      'actionFailedMsg': 'فشل الإجراء. يرجى المحاولة مرة أخرى.',
      'navPayments': 'المدفوعات',
      'homeworkOversightSubtitle': 'مراجعة الواجبات وتسليمات الطلاب',
      'tuitionOverviewHeader': 'ملخص الرسوم',
      'bankAccountsTitle': 'الحسابات البنكية',
      'sendRemindersShort': 'إرسال تذكير',
      'issueFeeSubtitle': 'إصدار رسوم شهرية',
      'sendRemindersSubtitle': 'تنبيه أولياء الأمور',
      'addBankAccountAction': 'إضافة حساب بنكي',
      'bankNameLabel': 'اسم البنك / المحفظة',
      'bankNameHint': 'مثال: بنك أواش، بنك داشن',
      'accountNumberLabel': 'رقم الحساب',
      'accountNumberHint': 'مثال: 01320012345678',
      'atLeastOneBankRequiredMsg': 'أضف بنكاً واحداً على الأقل مع الاسم ورقم الحساب.',
      'removeBankTooltip': 'حذف البنك',
      'unableToOpenChatMsg': 'تعذر فتح المحادثة الآن. يرجى المحاولة مرة أخرى.',
      'searchParentChatsHint': 'ابحث في محادثات الأستاذ أو المدير...',
      'pendingDuesTitle': 'المستحقات المعلقة ({count})',
      'tapInvoiceToPayHint': 'اضغط على الفاتورة لاختيارها للدفع',
      'selectedForPaymentTag': 'محدد',
      'copiedShortAction': 'تم النسخ',
      'juzSurahProgressCount': 'سورة {current}/{total}',
      'todayShortLabel': 'اليوم',
      'unableToSendMessageMsg': 'تعذر إرسال الرسالة. يرجى المحاولة مرة أخرى.',
      'navAttendance': 'الحضور',
      'ethMonth1': 'مسكرم',
      'ethMonth2': 'تكمت',
      'ethMonth3': 'هدار',
      'ethMonth4': 'تهساس',
      'ethMonth5': 'تر',
      'ethMonth6': 'يكاتيت',
      'ethMonth7': 'مغابيت',
      'ethMonth8': 'ميازيا',
      'ethMonth9': 'غنبوت',
      'ethMonth10': 'سني',
      'ethMonth11': 'حملي',
      'ethMonth12': 'نحاسي',
      'ethMonth13': 'باغومي',
      'ethEraSuffix': 'بالتقويم الإثيوبي',
      'gregorianCalendarLabel': 'ميلادي',
      'ethiopianCalendarLabel': 'إثيوبي',
      'monthLabel': 'الشهر',
      'yearLabel': 'السنة',
      'dayLabel': 'اليوم',
      'dueDateShortLabel': 'تاريخ الاستحقاق',
      'enrollmentStartDateLabel': 'تاريخ بدء التسجيل',
      'amountEtbLabel': 'الرسوم الشهرية (ETB)',
      'sponsorshipStatusTitle': 'الكفالة وفئة الرسوم',
      'sponsorshipTierLabel': 'نوع الرسوم',
      'regularTuitionLabel': 'رسوم كاملة',
      'partialSponsorshipLabel': 'كفالة جزئية',
      'fullSponsorshipLabel': 'كفالة كاملة',
      'fullSponsorshipExplain': 'الطالب المكفول كفالة كاملة يُعفى من الرسوم الشهرية وتختفي خيارات الدفع لولي الأمر.',
      'sponsoredStudentBannerDesc': 'هذا الطالب مكفول بالكامل. لا يلزم دفع رسوم شهرية أو رفع إيصال.',
      'partialPayableSuffix': 'المستحق بعد الكفالة',
      'partialSponsorshipBreakdown': 'الإجمالي {base} • الكفالة -{sponsored}',
      'includesRegistrationBadge': 'يشمل رسوم التسجيل {fee}',
      'sponsoredCoverageLabel': 'مبلغ الكفالة (ETB)',
      'includeRegistrationFeeLabel': 'إضافة رسوم التسجيل (طالب جديد)',
      'registrationFeeAmountLabel': 'رسوم التسجيل (ETB)',
      'registrationFeeShortTag': 'رسوم التسجيل',
      'parentPaysNetLabel': 'يدفع ولي الأمر',
      'saveSponsorshipAction': 'حفظ الكفالة',
      'studentMarkedSponsoredMsg': 'تم تعيين {name} كمكفول بالكامل.',
      'invalidPartialSponsorError': 'يجب أن يكون مبلغ الكفالة أكبر من 0 وأقل من الرسوم الأساسية.',
      'teacherAttendanceHeader': 'حضور ورديات المعلم',
      'teacherAttendanceTitle': 'حضور المعلمين',
      'teacherAttendanceSubtitle': 'اعتماد الحضور اليومي وعرض التقارير',
      'teacherAttendanceLoggedMsg': 'تم إرسال تسجيل الحضور للاعتماد.',
      'teacherAttendanceReviewedMsg': 'تم اعتماد {name}: {status}.',
      'teacherAttendanceStatus_pending': 'قيد المراجعة',
      'teacherAttendanceStatus_present': 'حاضر',
      'teacherAttendanceStatus_late': 'متأخر',
      'teacherAttendanceStatus_absent': 'غائب',
      'teacherAttendanceStatus_excused': 'بعذر',
      'teacherAttendanceStatus_rejected': 'مرفوض',
      'pendingApprovalShort': 'قيد الاعتماد',
      'todayShiftsTitle': 'ورديات اليوم',
      'addAfternoonShiftAction': 'تسجيل وردية المساء',
      'recordsCountMeta': '{count} سجل',
      'noTeacherAttendanceYetTitle': 'لا توجد سجلات حضور',
      'noTeacherAttendanceYetDesc': 'ستظهر هنا تسجيلات حضورك الصباحية والمسائية بمجرد إرسالها.',
      'noAdminTeacherAttendanceDesc': 'لا توجد سجلات حضور معلمين لهذا التاريخ والتصفية.',
      'afternoonShiftLabel': 'المساء',
      'morningShiftLabel': 'الصباح',
      'allShiftsLabel': 'كل الورديات',
      'shiftLabel': 'الوردية',
      'checkedInAtTime': 'سجّل الساعة {time}',
      'logAttendanceAction': 'تسجيل الحضور الآن',
      'teacherClassesCountTag': '{count} فصول',
      'dailyReviewTab': 'المراجعة اليومية',
      'reportsTab': 'التقارير',
      'weeklyReportTab': 'أسبوعي',
      'monthlyReportTab': 'شهري',
      'notCheckedInSectionTitle': 'لم يسجلوا الحضور بعد',
      'attendanceRateShort': 'نسبة الحضور',
      'avgCheckInMeta': 'المتوسط {time} • ص: {m} • م: {a}',
      'editClassTitle': 'تعديل الفصل',
      'saveChangesAction': 'حفظ التغييرات',
      'classUpdatedSuccessMsg': 'تم تحديث الفصل بنجاح.',
      'selectClassesPrompt': 'اختر فصلاً واحداً أو أكثر لهذا المعلم:',
      'studentBackgroundSection': 'بيانات السكن والتعليم',
      'studentCityLabel': 'المدينة / البلدة',
      'studentCityHint': 'مثال: أديس أبابا',
      'studentWoredaLabel': 'الوريدا / الحي',
      'studentWoredaHint': 'مثال: وريدا 04',
      'educationStatusLabel': 'الحالة التعليمية',
      'educationStatusHint': 'مثال: الصف الخامس، ثانوي، تفرغ للحفظ',
      'eduPresetKg': 'روضة',
      'eduPresetElementary': 'ابتدائي (1-8)',
      'eduPresetMiddle': 'إعدادي (5-8)',
      'eduPresetHighSchool': 'ثانوي',
      'eduPresetUniversity': 'جامعي',
      'eduPresetFullTimeHifz': 'تفرغ للحفظ',
      'notSpecifiedLabel': 'غير محدد',
      'juzNumber': 'الجزء {juz}',
      'logHifzDialogTitle': 'تسجيل الحفظ — {name}',
      'hifzSessionTypeLabel': 'نوع جلسة التسميع',
      'hifzTypeSabaq': 'السبق (جديد)',
      'hifzTypeSabqi': 'المراجعة القريبة',
      'hifzTypeManzil': 'المنزل (تثبيت)',
      'mistakesCountLabel': 'الأخطاء',
      'tajweedNotesOptionalLabel': 'ملاحظات التجويد (اختياري)',
      'tajweedNotesHint': 'مثال: أداء ممتاز في المخارج مع مراجعة المدود',
      'hifzLoggedSuccessMsg': 'تم تسجيل حفظ {name} بنجاح.',
      'failedLogHifzMsg': 'تعذر حفظ سجل الحفظ: {error}',
      'ayahRangeSummary': 'الآيات {from}-{to}',
      'mistakesBadgeCount': '{count} أخطاء',
      'fullStudentReportTitle': 'التقرير الشامل للطالب',
      'viewFullReportAction': 'التقرير الشامل',
      'studentProfileBackgroundTitle': 'بيانات الطالب والتسجيل',
      'hifzLogTab': 'سجل الحفظ',
      'hifzSessionsCountLabel': 'سجلات الحفظ',
      'noHifzLogsYetTitle': 'لا توجد سجلات حفظ بعد',
      'noHifzLogsYetDesc': 'ستظهر هنا جلسات الحفظ والمراجعة اليومية المسجلة من المعلم.',
      'noWeeklyReportsYetDesc': 'لم يتم إرسال تقارير أسبوعية لهذا الطالب بعد.',
      'last7DaysFilter': 'آخر 7 أيام',
      'last30DaysFilter': 'آخر 30 يوماً',
      'allTimeFilter': 'كل الفترات',
      'markedByTeacherMeta': 'سجّله {name}',
      'totalMistakesMeta': 'إجمالي الأخطاء: {count}',
    },

    // =========================================================================
    // AMHARIC (አማርኛ) - Ge'ez Script
    // =========================================================================
    'am': {
      // General & Common
      'appName': 'ኸይሩኩም የቁርኣን ማዕከል',
      'greeting': 'ሰላም ለእናንተ ይሁን',
      'save': 'አስቀምጥ',
      'cancel': 'ሰርዝ',
      'delete': 'አጥፋ',
      'confirm': 'አረጋግጥ',
      'close': 'ዝጋ',
      'retry': 'እንደገና ሞክር',
      'search': 'ፈልግ',
      'live': 'ቀጥታ',
      'all': 'ሁሉም',
      'pending': 'በመጠባበቅ ላይ',
      'submitted': 'የገባ',
      'approved': 'የጸደቀ',
      'rejected': 'ተቀባይነት ያጣ',
      'overdue': 'ያለፈበት',
      'none': 'የለም',
      'viewAll': 'ሁሉንም ተመልከት',
      'post': '+ ለጥፍ',
      'optional': 'አማራጭ',
      'submit': 'ላክ',
      'create': 'ፍጠር',
      'edit': 'አርትዕ',
      'update': 'አዘምን',
      'loading': 'በመጫን ላይ...',
      'copiedToClipboard': 'ወደ ክሊፕቦርድ ተቀድቷል።',
      'yes': 'አዎ',
      'no': 'አይ',
      'today': 'ዛሬ',
      'yesterday': 'ትናንት',
      'now': 'አሁን',

      // Navigation Bar
      'navHome': 'ዋና ገጽ',
      'navCircles': 'ክፍሎች',
      'navMessages': 'መልእክቶች',
      'navResources': 'የቤት ሥራ',
      'navHomework': 'የቤት ሥራ',
      'navMore': 'ተጨማሪ',

      // Roles
      'roleSuperadmin': 'ዋና አስተዳዳሪ',
      'roleAdmin': 'የማዕከሉ አስተዳዳሪ',
      'roleTeacher': 'ኡስታዝ',
      'roleParent': 'ወላጅ',
      'roleStudent': 'ተማሪ',

      // Auth & Splash
      'welcomeBack': 'እንኳን በደህና ተመለሱ',
      'signInToAccount': 'ወደ ኸይሩኩም ፖርታል ይግቡ',
      'createAccount': 'አዲስ መለያ ፍጠር',
      'haveInviteCode': 'የግብዣ ኮድ አለዎት?',
      'signIn': 'ግባ',
      'signUp': 'መለያ ፍጠር',
      'email': 'ኢሜይል',
      'password': 'የይለፍ ቃል',
      'forgotPassword': 'የይለፍ ቃል ረስተዋል?',
      'resetPassword': 'የይለፍ ቃል ዳግም አስጀምር',
      'enterEmailAndPassword': 'እባክዎ ኢሜይል እና የይለፍ ቃል ያስገቡ።',
      'invitationCode': 'የግብዣ ኮድ',
      'joinWithCode': 'መለያ አንቃ',
      'loadingPortal': 'ፖርታሉ በመዘጋጀት ላይ ነው...',

      // Dashboard
      'academyOverview': 'የማዕከሉ አጠቃላይ እይታ',
      'quickActions': 'ፈጣን እርምጃዎች',
      'schoolAnnouncements': 'የማዕከሉ ማስታወቂያዎች',
      'officialCirculars': 'ኦፊሴላዊ መግለጫዎች እና መርሃ ግብሮች',
      'studentsCount': 'ተማሪዎች',
      'circlesCount': 'ክፍሎች',
      'ustazsCount': 'ኡስታዞች',
      'postNotice': 'ማስታወቂያ ለጥፍ',
      'inviteCodes': 'የግብዣ ኮዶች',
      'addStudent': 'ተማሪ መዝግብ',
      'studyCircles': 'ክፍሎች',
      'centerManagement': 'የማዕከሉ አስተዳደር',
      'dailyHifzSummary': 'ዕለታዊ የሂፍዝ እና የተገኝነት ማጠቃለያ',

      // Student Enrollment
      'enrollStudent': 'አዲስ ተማሪ መመዝገብ',
      'studentFullName': 'የተማሪ ሙሉ ስም',
      'studentAge': 'የተማሪው ዕድሜ (በዓመታት) *',
      'studentPhoto': 'የተማሪ ፎቶ (አማራጭ)',
      'assignedCircle': 'የተመደበ ክፍል',
      'parentLinkage': 'የወላጅ ግንኙነት',
      'startingMilestone': 'የሂፍዝ መነሻ ደረጃ',
      'juzLabel': 'ጁዝዕ (1-30)',
      'surahLabel': 'ሱራህ (1-114)',
      'parentEmailOptional': 'የወላጅ ኢሜይል (አማራጭ)',

      // User Management
      'userManagement': 'የተጠቃሚዎች አስተዳደር',
      'teachersTab': 'ኡስታዞች',
      'parentsTab': 'ወላጆች',
      'adminsTab': 'አስተዳዳሪዎች',
      'invitesTab': 'ግብዣዎች',
      'promoteUser': 'ደረጃ አሳድግ / ሚና ቀይር',
      'suspendUser': 'መለያ አግድ',
      'reactivateUser': 'መለያ አንቃ',
      'removeUser': 'ተጠቃሚ አስወግድ',
      'updatePhoto': 'ፎቶ ቀይር',
      'activeStatus': 'ንቁ',
      'suspendedStatus': 'የታገደ',

      // Fees & Payments
      'tuitionAndFees': 'የትምህርት ክፍያ እና ወጪዎች',
      'issueFee': 'ክፍያ አውጣ',
      'feeStartDate': 'ክፍያ የሚጀምርበት ቀን',
      'feeAmount': 'የክፍያ መጠን',
      'feeMonth': 'የትምህርት ወር',
      'monthlyFeeReminder': 'የወርሃዊ ክፍያ ማሳሰቢያ',
      'uploadReceipt': 'ደረሰኝ ጫን',
      'receiptProof': 'የባንክ ደረሰኝ ማረጋገጫ',
      'verifyReceipt': 'ደረሰኝ አረጋግጥ',
      'approvePayment': 'ክፍያ አጽድቅ',
      'rejectPayment': 'ክፍያ ውድቅ አድርግ',
      'accessRestrictedFees':
          'የክፍያ መረጃዎች የሚፈቀዱት ለዋና አስተዳዳሪ እና ለወላጆች ብቻ ነው።',
      'sendMonthlyReminders': 'ወርሃዊ ማሳሰቢያ ላክ',
      'allPayments': 'ሁሉም',
      'pendingReview': 'በግምገማ ላይ',
      'collectedTotal': 'የተሰበሰበ',
      'markAsPaid': 'በጥሬ ገንዘብ ተከፍሏል',
      'accountNumber': 'የሂሳብ ቁጥር',
      'schoolPaymentDetails': 'የማዕከሉ የባንክ ዝርዝር',

      // Messaging & Chat
      'messagesSubtitleAdmin': 'ከኡስታዞች እና ከወላጆች ጋር ቀጥታ ውይይት',
      'messagesSubtitleTeacher': 'የክፍል ወላጆች፣ ኡስታዞች እና አስተዳዳሪ',
      'messagesSubtitleParent': 'ከኡስታዝ እና ከአስተዳዳሪ ጋር ቀጥታ መገናኛ',
      'searchChatsHint': 'ውይይቶችን፣ ወላጆችን ወይም ክፍሎችን ፈልግ...',
      'ustazDirect': 'የልጁ ኡስታዝ',
      'directorDirect': 'የማዕከሉ ዳይሬክተር',
      'classParents': 'የክፍል ወላጆች',
      'allContacts': 'ሁሉም እውቂያዎች',
      'noConversationsYet': 'እስካሁን ምንም ውይይት የለም',
      'noChatsMatching': 'ተዛማጅ ውይይት አልተገኘም',
      'startNewChat': 'አዲስ ውይይት ጀምር',
      'clearSearch': 'ፍለጋን አጽዳ',
      'loadingConversations': 'ውይይቶች በመጫን ላይ ናቸው...',
      'couldNotLoadMessages': 'መልእክቶችን መጫን አልተቻለም',
      'newChat': 'አዲስ ውይይት',
      'chooseContactSubtitle': 'የተረጋገጠ የማዕከል እውቂያ ይምረጡ',
      'filterContactsHint': 'በስም፣ በኢሜይል ወይም በሚና አጣራ...',
      'noContactsAvailable': 'ምንም እውቂያ አልተገኘም',
      'writeMessageHint': 'መልእክት ይጻፉ...',
      'holdMicHint': 'የድምጽ መልእክት ለመቅዳት ማይክሮፎኑን ተጭነው ይያዙ።',
      'deleteMessage': 'መልእክት ሰርዝ',
      'deleteMessageConfirm': 'ይህ መልእክት በውይይቱ ውስጥ ለሁሉም ሰው ይጠፋል።',
      'editMessage': 'መልእክት አርትዕ',
      'copyMessageText': 'ጽሑፍ ቅዳ',
      'shareAttachment': 'ፋይል አጋራ',
      'voiceMessage': 'የድምጽ መልእክት',
      'photoAttachment': 'ፎቶ',
      'documentAttachment': 'ሰነድ',

      // Students, Attendance & Homework
      'studentRoster': 'የተማሪዎች ዝርዝር',
      'dailyAttendance': 'ዕለታዊ ተገኝነት',
      'present': 'ተገኝቷል',
      'lateStatus': 'ዘግይቷል',
      'absent': 'ቀርቷል',
      'excused': 'በፈቃድ የቀረ',
      'weeklyReport': 'ሳምንታዊ ሪፖርት',
      'weeklyReports': 'ሳምንታዊ ሪፖርቶች',
      'requestExcuse': 'የፈቃድ ጥያቄ አቅርብ',
      'submitExcuse': 'ጥያቄ ላክ',
      'approveAndExcuse': 'አጽድቅና ፍቀድ',
      'decline': 'ውድቅ አድርግ',
      'markAllPresent': 'ሁሉም ተገኝተዋል በል',
      'sabaq': 'ሰበቅ (አዲስ ትምህርት)',
      'sabqi': 'ሰብቂ (የቅርብ ክለሳ)',
      'manzil': 'መንዚል (ማጽናት)',
      'tajweedEvaluation': 'የተጅዊድ ግምገማ',
      'assignedHomework': 'የቁርኣን እና የተጅዊድ የቤት ሥራ',
      'assignHomework': 'የቁርኣን የቤት ሥራ ስጥ',
      'practiceAtHome': 'በቤት ልምምድ',
      'confirmPractice': 'ልምምዱን አረጋግጥ',
      'endorseSubmission': 'ግምገማ ስጥ',
      'submitEndorsement': 'ግምገማ ላክ',
      'createHalaqahCircle': 'ክፍል ፍጠር',
      'manageCircles': 'ክፍሎችን አስተዳድር',

      // Announcements & Invites
      'schoolCirculars': 'የማዕከሉ ማስታወቂያዎች',
      'postAnnouncement': 'ማስታወቂያ አውጣ',
      'targetAudience': 'ዒላማ ተመልካቾች',
      'everyone': 'ሁሉም ሰው',
      'teachersOnly': 'ኡስታዞች ብቻ',
      'parentsOnly': 'ወላጆች ብቻ',
      'urgentNotice': 'እንደ አስቸኳይ ምልክት አድርግ',
      'generateInviteCode': 'የግብዣ ኮድ ፍጠር',
      'selectRole': 'ሚና ይምረጡ',

      // Settings & Account Management
      'portalSettings': 'የፖርታል ቅንብሮች',
      'portalSettingsSubtitle': 'ገጽታ፣ ቋንቋ እና የመለያ ደህንነት',
      'appearance': 'ገጽታ',
      'language': 'ቋንቋ / Language / اللغة',
      'warmSanctuary': 'ብሩህ ገጽታ',
      'emeraldNight': 'ጨለማ ገጽታ',
      'systemTheme': 'ስርዓት',
      'daylightIvory': 'ሁልጊዜ ብሩህ',
      'midnightPine': 'ሁልጊዜ ጨለማ',
      'systemAuto': 'ከመሣሪያው ጋር አዛምድ',
      'accountAndSecurity': 'መለያ እና ደህንነት',
      'editProfile': 'መገለጫ አርትዕ',
      'editNameAndPhone': 'ስም እና ስልክ አርትዕ',
      'fullName': 'ሙሉ ስም',
      'phoneOptional': 'ስልክ ቁጥር (አማራጭ)',
      'emailAddress': 'ኢሜይል አድራሻ',
      'changePassword': 'የይለፍ ቃል ቀይር',
      'newPassword': 'አዲስ የይለፍ ቃል',
      'confirmPassword': 'አዲሱን የይለፍ ቃል አረጋግጥ',
      'passwordsDoNotMatch': 'የይለፍ ቃሎቹ አይዛመዱም።',
      'passwordTooShort': 'የይለፍ ቃል ቢያንስ 6 ቁምፊዎች መሆን አለበት።',
      'passwordUpdated': 'የይለፍ ቃል በተሳካ ሁኔታ ተቀይሯል።',
      'profileUpdated': 'የመገለጫ መረጃ ተዘምኗል።',
      'profilePhotoUpdated': 'የመገለጫ ፎቶ በተሳካ ሁኔታ ተዘምኗል።',
      'profilePhotoRemoved': 'የመገለጫ ፎቶ ተወግዷል።',
      'chooseFromGallery': 'ከጋለሪ ምረጥ',
      'takePhoto': 'ፎቶ አንሳ',
      'removePhoto': 'ፎቶ አስወግድ',
      'notifications': 'ማሳወቂያዎች እና መረጃ',
      'notificationsEnabled': 'ማሳወቂያዎች በርተዋል',
      'notificationsDisabled': 'ማሳወቂያዎች ጠፍተዋል',
      'enableNotifications': 'ማሳወቂያዎችን አንቃ',
      'aboutApp': 'ኸይሩኩም ፖርታል',
      'appVersion': 'ስሪት 2.0 • ዋና እትም',
      'signOut': 'ውጣ',
      'signOutConfirm': 'እርግጠኛ ነዎት ከመለያዎ መውጣት ይፈልጋሉ?',

      // Offline-First & Auto-Sync
      'offlineModeViewingSaved': 'ከመስመር ውጭ — የተቀመጠ መረጃ በማየት ላይ',
      'offlinePendingChanges': 'ለውጦች በመሣሪያው ላይ ተቀምጠዋል',
      'offlineWillSync': 'በራስ-ሰር ይመሳሰላል',
      'syncingPendingChanges': 'በመጠባበቅ ላይ ያሉ ለውጦችን በማመሳሰል ላይ...',
      'failedSyncTapToReview': 'ያልተመሳሰሉ ለውጦች — ለመገምገም ይንኩ',
      'allChangesSynced': 'ሁሉም ለውጦች ተመሳስለዋል',
      'syncAndOfflineStorage': 'ማመሳሰል እና ከመስመር ውጭ ማከማቻ',
      'syncQueueSubtitle': 'በመጠባበቅ ላይ ያሉ ከመስመር ውጭ ለውጦች',
      'syncNow': 'አሁን አመሳስል',
      'retryAll': 'ሁሉንም እንደገና ሞክር',
      'discard': 'አስወግድ',
      'noPendingChanges': 'ምንም በመጠባበቅ ላይ ያለ ለውጥ የለም',
      'allCaughtUpMessage':
          'ሁሉም መገኘት፣ ሪፖርቶች፣ መልዕክቶች እና ደረሰኞች ከደመና ጋር ተመሳስለዋል።',
      'lastSynced': 'መጨረሻ የተመሳሰለበት',
      'neverSynced': 'በዚህ ክፍለ ጊዜ ገና አልተመሳሰለም',
      'statusOnline': 'በመስመር ላይ',
      'statusOffline': 'ከመስመር ውጭ',
      'internetRequiredAction': 'ለዚህ ተግባር የኢንተርኔት ግንኙነት ያስፈልጋል።',
      'signOutUnsyncedWarning':
          'ወደ መስመር ከመመለስዎ በፊት ከወጡ በቋሚነት የሚጠፉ ያልተመሳሰሉ ከመስመር ውጭ ለውጦች አሉዎት።',
      'savedOfflineQueued':
          'ከመስመር ውጭ ተቀምጧል — ግንኙነት ሲመለስ በራስ-ሰር ይመሳሰላል።',
      'syncingStatus': 'በማመሳሰል ላይ',
      'openStatus': 'ያልተያዘ',
      'currentJuzMetric': 'የአሁኑ ጁዝ',
      'ayahMetric': 'አንቀጽ',
      'ayahValueLabel': 'አንቀጽ {ayah}',
      'receiptAttachedInspect': 'የደረሰኝ ምስል ተያይዟል • ለመመርመር ይንኩ',
      'studentGender': 'ጾታ',
      'male': 'ወንድ',
      'female': 'ሴት',
      'editStudent': 'የተማሪ መረጃ አስተካክል',
      'studentEnrolledMsg': '"{name}" በተሳካ ሁኔታ ተመዝግቧል።',
      'studentUpdatedMsg': 'የ"{name}" መረጃ በተሳካ ሁኔታ ታድሷል።',
      'enrollmentFailedMsg': 'ምዝገባው አልተሳካም፦ {error}',
      'updateFailedMsg': 'ማዘመን አልተሳካም፦ {error}',
      'noHalaqahsYetMsg': 'እስካሁን ክፍሎች የሉም። መጀመሪያ ክፍል ይፍጠሩ።',
      'parentFallbackWithValue': '{name} ({contact})',
      'portalTagline': 'የወላጆችና የመምህራን የቁርኣን ትብብር ፖርታል',
      'roleGroup': 'ቡድን',
      'userFallback': 'ተጠቃሚ',
      'administratorTitle': 'አስተዳዳሪ',
      'centerDirectorTitle': 'የማዕከሉ ዳይሬክተር',
      'centerAdministrationTitle': 'የማዕከሉ አስተዳደር',
      'assignedUstazTitle': 'የተመደቡ ኡስታዝ',
      'studyCircleFallback': 'ክፍል',
      'accessRestrictedTitle': 'መዳረሻ የተገደበ',
      'sessionPermissionsUnverified': 'የክፍለ ጊዜ ፈቃዶችዎን ማረጋገጥ አልተቻለም።',
      'unknownError': 'ያልታወቀ ስህተት',
      'unableToConnectServer': 'ከአገልጋዩ ጋር መገናኘት አልተቻለም።',
      'justNow': 'ልክ አሁን',
      'minutesAgo': 'ከ{count} ደቂቃ በፊት',
      'minutesShort': '{count}ደ',
      'hoursAgo': 'ከ{count} ሰዓት በፊት',
      'amLabel': 'ጥዋት',
      'pmLabel': 'ከሰዓት',
      'reminderTag': 'ማስታወሻ',
      'noticeTag': 'ማሳሰቢያ',
      'timeForPrayerDefault': 'የሰላት ሰዓት ደርሷል',
      'prayerReminderBodyDefault': 'አላህን ለማስታወስ ጸጥ ያለ ጊዜ ይውሰዱ።',
      'adhanPrayerReminderTitle': 'የአዛንና የሰላት ማስታወሻ',
      'understood': 'ገባኝ',
      'savingProgress': 'በማስቀመጥ ላይ...',
      'submittingProgress': 'በመላክ ላይ...',
      'assigningProgress': 'በመመደብ ላይ...',
      'changeAction': 'ቀይር',
      'copyAction': 'ቅዳ',
      'copyCodeTooltip': 'ኮዱን ቅዳ',
      'copiedCodeMsg': '"{code}" ወደ ክሊፕቦርድ ተቀድቷል።',
      'copiedLabelMsg': '{label} ወደ ክሊፕቦርድ ተቀድቷል።',
      'activeTag': 'ንቁ',
      'usedTag': 'ጥቅም ላይ የዋለ',
      'activeLabel': 'ንቁ',
      'reviewAction': 'ገምግም',
      'juzOf30': 'ጁዝ {juz} ከ30',
      'juzShort': 'ጁዝ {juz}',
      'juzSurahAyahSummary': 'ጁዝ {juz} • {surah}፣ አንቀጽ {ayah}',
      'languageEnglishLabel': 'እንግሊዝኛ',
      'languageArabicLabel': 'ዓረብኛ',
      'languageAmharicLabel': 'አማርኛ',
      'studentCountOne': '1 ተማሪ ተመዝግቧል',
      'studentCountMany': '{count} ተማሪዎች ተመዝግበዋል',
      'ustazStudentsMeta': 'ኡስታዝ: {name} • {countLabel}',
      'dailyCurriculumDesc': 'የዕለት ተዕለት ትምህርት፦ ሰበቅ (አዲስ ሐፍዝ)፣ ሰብቂ (የቅርብ ክለሳ) እና መንዚል (ጠቅላላ ክለሳ)። የዕለት ክትትል ይመዝግቡና ወላጆችን ያሳውቁ።',
      'classRosterHeader': 'የክፍሉ ተማሪዎች ዝርዝር',
      'noStudentsCurrentlyAssigned': 'በአሁኑ ጊዜ የተመደቡ ተማሪዎች የሉም።',
      'manageUsersSubtitle': 'መምህራንን፣ ወላጆችን፣ የክፍል ምደባዎችን እና መዳረሻን ያስተዳድሩ',
      'manageCirclesSubtitle': 'ክፍሎችን ይፍጠሩ፣ ኡስታዞችን ይመድቡ እና ምዝገባን ይመልከቱ',
      'generateInvitesSubtitle': 'ለመምህራንና ለወላጆች የምዝገባ ኮዶችን ያመንጩ',
      'rosterAndCurriculumMeta': '{circle} • ዝርዝር እና ስርዓተ ትምህርት',
      'broadcastNoticesSubtitle': 'ለወላጆችና ለመምህራን ማስታወቂያዎችን ያሰራጩ',
      'parentFeesSubtitle': 'የባንክ ደረሰኞችን ይስቀሉ እና ወርሃዊ ክፍያ ሁኔታን ይመልከቱ',
      'adminFeesSubtitle': 'ወርሃዊ ክፍያ ይላኩ፣ ደረሰኞችን ያረጋግጡ እና የዘገዩ ማንቂያዎችን ይላኩ',
      'centerSetupTitle': 'የማዕከሉ ዝግጅት',
      'completeOnboardingSubtitle': 'ሁሉንም ክፍሎች ለማስጀመር ዝግጅቱን ያጠናቅቁ',
      'stepsOf3': '{count} ከ3',
      'checklistStep1': 'ክፍል ይፍጠሩ',
      'checklistStep2': 'የኡስታዝ መጋበዣ ኮድ ያመንጩ',
      'checklistStep3': 'የመጀመሪያውን ተማሪ ይመዝግቡ',
      'createFirstHalaqahAction': 'የመጀመሪያውን ክፍል ይፍጠሩ',
      'generateTeacherCodeAction': 'የመምህር መጋበዣ ኮድ ያመንጩ',
      'enrollFirstStudentAction': 'የመጀመሪያውን ተማሪ ይመዝግቡ',
      'assignedStudyCircleHeader': 'የተመደበ ክፍል',
      'studentsBadgeLabel': '{count} ተማሪዎች',
      'studentBadgeOne': '1 ተማሪ',
      'todaysAttendanceLabel': 'የዛሬ ክትትል',
      'markedProgressLabel': '{marked} / {total} ተመዝግቧል',
      'pendingExcusesNoticeOne': '1 በመጠባበቅ ላይ ያለ የመቅረት ይቅርታ ጥያቄ',
      'pendingExcusesNoticeMany': '{count} በመጠባበቅ ላይ ያሉ የመቅረት ይቅርታ ጥያቄዎች',
      'takeAttendanceAction': 'ክትትል ይውሰዱ',
      'homeworkLabel': 'የቤት ሥራ',
      'familyLearningHubHeader': 'የቤተሰብ ትምህርት ማዕከል',
      'welcomeParentFallback': 'እንኳን ደህና መጡ ወላጅ',
      'enrolledCountBadge': '{count} ተመዝግቧል',
      'todayAttBadge': 'ዛሬ፦ {status}',
      'noChildrenLinkedBanner': 'እስካሁን ከመለያዎ ጋር የተገናኙ ልጆች የሉም። እባክዎ የማዕከሉን አስተዳደር ያነጋግሩ።',
      'learningProgressAction': 'የትምህርት እድገት',
      'noAnnouncementsTitle': 'እስካሁን ማስታወቂያዎች የሉም',
      'noAnnouncementsDesc': 'ኦፊሴላዊ መግለጫዎችና የማዕከሉ ማስታወቂያዎች እንደታተሙ እዚህ ይታያሉ።',
      'pinnedTag': 'የተሰካ',
      'centerNoticeTag': 'የማዕከሉ ማስታወቂያ',
      'attachmentFallback': 'አባሪ ፋይል',
      'tapToOpenConvo': 'ውይይቱን ለመክፈት ይንኩ',
      'messageClassParentTitle': 'የክፍሉን ወላጅ ያነጋግሩ',
      'selectParentFromCircle': 'ከ{circle} ክፍል ወላጅ ይምረጡ',
      'noStudentsInClassTitle': 'በክፍሉ ውስጥ ተማሪዎች የሉም',
      'noStudentsInCircleMsg': 'በአሁኑ ጊዜ በክፍልዎ ውስጥ የተመደቡ ተማሪዎች የሉም።',
      'noLinkedParentMsg': '{name} እስካሁን የተገናኘ የወላጅ መለያ የለውም።',
      'couldNotOpenChatMsg': 'ውይይቱን መክፈት አልተቻለም፦ {error}',
      'couldNotStartChatMsg': 'ውይይቱን መጀመር አልተቻለም፦ {error}',
      'adminMessagingHubTitle': 'የአስተዳደር መልእክት ማዕከል',
      'adminMessagingHubSubtitle': 'ቀጥተኛ ውይይት ወይም የክፍል ቡድን ይጀምሩ',
      'messageTeacherOrParent': 'መምህር ወይም ወላጅ ያነጋግሩ',
      'browseActiveContacts': 'ሁሉንም ንቁ መምህራንና ወላጆችን ይመልከቱ',
      'studyCircleParentsGroupFallback': 'የክፍል ወላጆች ቡድን',
      'failedToCreateGroupMsg': 'ቡድኑን መፍጠር አልተቻለም፦ {error}',
      'createParentGroupTitle': 'የክፍል ወላጆች ቡድን ይፍጠሩ',
      'createParentGroupSubtitle': 'ከክፍሉ ወላጆች ጋር የቡድን ውይይት',
      'studentContactMeta': 'ተማሪ፦ {name} • {phone}',
      'tajweedAndRecitationHeader': 'ተጅዊድ እና ቂርኣት',
      'assignSurahGoalsHint': 'ለክፍልዎ የሱራ ግቦችን እና የተጅዊድ ሕጎችን ይመድቡ፤ ወላጆች የቤት ልምምድ ሲመዘግቡ ይገምግሙ።',
      'noHomeworkFoundTitle': 'ምንም የቤት ሥራ አልተገኘም',
      'noHomeworkForCircleMsg': 'ለ{circle} እስካሁን የቤት ሥራ አልተሰጠም። የመጀመሪያውን የቂርኣት ግብ ለመስጠት "{action}"ን ይንኩ።',
      'practicedAtHomeCount': '{completed} ከ{total} በቤት ተለማምደዋል',
      'noStudentsInHalaqahTitle': 'በክፍሉ ውስጥ ተማሪዎች የሉም',
      'noEnrolledStudentsHalaqahMsg': 'በዚህ ክፍል ውስጥ የተመዘገቡ ተማሪዎች አልተገኙም።',
      'reviewedStatus': 'ተገምግሟል',
      'practicedStatus': 'ተለማምዷል',
      'needsPracticeStatus': 'ልምምድ ያስፈልጋል',
      'homeRepetitionsLine': 'የቤት ድግግሞሽ፦ ከወላጅ ጋር {count} ጊዜ ተቀርቷል',
      'parentNoteQuote': 'የወላጅ ማስታወሻ፦ "{note}"',
      'ratingExcellent': 'በጣም ጥሩ',
      'ratingVeryGood': 'በጣም ደህና',
      'ratingGood': 'ጥሩ',
      'ratingNeedsRevision': 'ክለሳ ያስፈልገዋል',
      'ratingFeedbackLine': 'ደረጃ፦ {rating} • "{feedback}"',
      'submissionEndorsedMsg': 'የ{name} ልምምድ ተረጋግጧል።',
      'homeworkAssignedMsg': 'የቤት ሥራው በተሳካ ሁኔታ ተመድቧል።',
      'noLinkedChildrenTitle': 'የተገናኙ ልጆች የሉም',
      'noLinkedChildrenDesc': 'በአሁኑ ጊዜ ከወላጅ መለያዎ ጋር የተገናኙ ልጆች የሉም። ልጆችዎን ለማስመዝገብ የማዕከሉን አስተዳደር ያነጋግሩ።',
      'tasksCountBadge': '{count} ተግባራት',
      'noHomeworkAssignedTitle': 'የተመደበ የቤት ሥራ የለም',
      'ustazNoHomeworkYetMsg': 'ኡስታዝ ለ{name} ክፍል እስካሁን የቤት ሥራ አልለጠፉም።',
      'surahAyahRange': '{surah} (አንቀጾች {from}–{to})',
      'surahAyahWithTeacher': '{surah} (አንቀጾች {from}–{to}) • ኡስታዝ፦ {teacher}',
      'dueDateLabel': 'ማስረከቢያ ቀን፦ {date}',
      'completedRepetitionsLine': 'ተጠናቋል፦ በቤት {count} ጊዜ ተቀርቷል',
      'yourNoteQuote': 'የእርስዎ ማስታወሻ፦ "{note}"',
      'ustazGradeLine': 'የኡስታዝ ደረጃ፦ {rating}',
      'feedbackQuote': 'አስተያየት፦ "{feedback}"',
      'markedPracticedMsg': 'ለ{name} ልምምድ ተመዝግቧል። ኡስታዙ እንዲያውቁት ተደርጓል።',
      'totalAssignmentsMeta': 'በሁሉም ክፍሎች በአጠቃላይ {count} የቤት ሥራዎች',
      'noHomeworkRecordedTitle': 'ምንም የቤት ሥራ አልተመዘገበም',
      'teachersNoHomeworkYetMsg': 'መምህራን በየትኛውም ክፍል እስካሁን የቤት ሥራ አልፈጠሩም።',
      'defaultEndorseFeedback': 'ማሻአላህ በጣም ጥሩ ቂርኣት እና ግልጽ ተጅዊድ።',
      'gradePracticeTitle': 'የ{name}ን ልምምድ ይገምግሙ',
      'recitationRatingLabel': 'የቂርኣት ደረጃ',
      'ustazFeedbackLabel': 'የኡስታዝ አስተያየት / ምክር',
      'ustazFeedbackHint': 'ለወላጅና ለተማሪ መመሪያ ያስገቡ...',
      'failedEndorseMsg': 'ግምገማውን መላክ አልተቻለም፦ {error}',
      'defaultHomeworkTitle': 'የሱራ ሐፍዝ እና ተጅዊድ',
      'defaultTajweedFocus': 'የጉና እና የኢኽፋእ ሕጎች',
      'defaultHomeworkInstructions': 'ትክክለኛውን መድ እና ጉና በመጠበቅ እያንዳንዱን አንቀጽ ቢያንስ 3 ጊዜ ይቅሩ።',
      'circlePrefixLabel': 'ክፍል፦ {circle}',
      'assignmentTitleLabel': 'የቤት ሥራ ርዕስ',
      'assignmentTitleHint': 'ለምሳሌ፦ የሱራ አል-ሙልክ ልምምድ',
      'surahNameLabel': 'የሱራ ስም',
      'fromAyahLabel': 'ከአንቀጽ',
      'toAyahLabel': 'እስከ አንቀጽ',
      'tajweedFocusLabel': 'የተጅዊድ ሕግ ትኩረት',
      'tajweedFocusHint': 'ለምሳሌ፦ ቀልቀላ፣ ጉና፣ መድ',
      'instructionsParentsStudentsLabel': 'ለወላጆችና ለተማሪዎች መመሪያ',
      'changeDateAction': 'ቀን ቀይር',
      'failedAssignHomeworkMsg': 'የቤት ሥራ መመደብ አልተቻለም፦ {error}',
      'defaultPracticeNote': 'ከወላጅ ጋር በጥሩ ሁኔታ ተቀርቷል።',
      'practiceForStudentTitle': 'የ{name} ልምምድ',
      'repetitionsQuestion': 'ልጅዎ በቤት ውስጥ ስንት ጊዜ ቀርቷል?',
      'repetitionsCountLabel': '{count} ድግግሞሽ',
      'parentNotesOptionalLabel': 'የወላጅ ማስታወሻ (አማራጭ)',
      'parentNotesHint': 'ለምሳሌ፦ በቀላሉ አንብቧል፣ አንቀጽ 7 ላይ ትንሽ ተቸግሯል...',
      'failedSavePracticeMsg': 'ልምምዱን ማስቀመጥ አልተቻለም፦ {error}',
      'assignedClassHeader': 'የተመደበ ክፍል',
      'allPresentSuccessMsg': 'ሁሉም የክፍሉ ተማሪዎች በተገኙበት ተመዝግቧል። ወላጆች እንዲያውቁት ተደርጓል።',
      'failedMarkAttendanceMsg': 'ክትትል መመዝገብ አልተቻለም፦ {error}',
      'allPresentAction': 'ሁሉም ተገኝተዋል',
      'pendingAbsenceExcusesTitle': 'በመጠባበቅ ላይ ያሉ የመቅረት ይቅርታዎች ({count})',
      'submittedByParentsSubtitle': 'ለግምገማ በወላጆች የቀረቡ',
      'reasonLabelValue': 'ምክንያት፦ {reason}',
      'absenceExcuseApprovedMsg': 'ለ{name} የመቅረት ይቅርታ ጸድቋል።',
      'failedApproveRequestMsg': 'ጥያቄውን ማጽደቅ አልተቻለም፦ {error}',
      'failedDeclineRequestMsg': 'ጥያቄውን ውድቅ ማድረግ አልተቻለም፦ {error}',
      'classAttendanceSheetTitle': 'የክፍል ክትትል መዝገብ',
      'classAttendanceSheetSubtitle': 'ክትትል ለመመዝገብ ሁኔታ ይንኩ፤ ወላጆች በራስ-ሰር ማሳወቂያ ያገኛሉ።',
      'noStudentsInThisCircleTitle': 'በዚህ ክፍል ውስጥ የተመዘገቡ ተማሪዎች የሉም',
      'studentsAssignedByAdminMsg': 'በአስተዳደሩ ወደ {circle} የተመደቡ ተማሪዎች እዚህ ይታያሉ።',
      'attendanceForDateLabel': 'የ{date} ክትትል',
      'todayDateParens': 'ዛሬ ({date})',
      'messageParentAction': 'ወላጅን ያነጋግሩ',
      'attendanceHistoryTitle': 'የክትትል ታሪክ',
      'studentMarkedStatusMsg': '{name} {status} ተብሎ ተመዝግቧል። ወላጅ እንዲያውቁት ተደርጓል።',
      'failedSaveAttendanceMsg': 'ክትትል ማስቀመጥ አልተቻለም፦ {error}',
      'noChildrenLinkedTitle': 'የተገናኙ ልጆች የሉም',
      'whenAdminEnrollsChildMsg': 'አስተዳደሩ ልጅዎን ሲያስመዘግብና ከመለያዎ ጋር ሲያገናኝ፣ የቁርኣን እድገታቸውና ክትትላቸው እዚህ ይታያል።',
      'myEnrolledChildrenHeader': 'የተመዘገቡ ልጆቼ ({count})',
      'messageUstazAction': 'ኡስታዙን ያነጋግሩ',
      'quranMemorizationProgressTitle': 'የቁርኣን ሐፍዝ እድገት',
      'unrecordedStatus': 'ያልተመዘገበ',
      'declinedStatus': 'ውድቅ የተደረገ',
      'excuseReasonLine': 'ምክንያት፦ {reason}',
      'noAttendanceLoggedTitle': 'እስካሁን የተመዘገበ ክትትል የለም',
      'dailyAttendanceAppearHereMsg': 'በኡስታዝ የተመዘገቡ የዕለት ክትትሎች እዚህ ይታያሉ።',
      'weeklyQuranProgressReportsTitle': 'ሳምንታዊ የቁርኣን እድገት ሪፖርቶች',
      'sabaqSabqiManzilSubtitle': 'የሰበቅ፣ ሰብቂ፣ መንዚል እና የተጅዊድ ግምገማዎች',
      'noWeeklyReportsTitle': 'እስካሁን ሳምንታዊ ሪፖርቶች የሉም',
      'weeklyReportsAppearHereMsg': 'ሳምንታዊ የሐፍዝና የተጅዊድ ግምገማዎች እንደታተሙ እዚህ ይታያሉ።',
      'parentContactLine': 'ወላጅ፦ {name}{contact}',
      'removeStudentConfirmTitle': '{name}ን ያስወግዱ?',
      'removeStudentConfirmBody': 'ይህ ተማሪውንና የተገናኙ መዝገቦችን ከዝርዝሩ በቋሚነት ያስወግዳል።',
      'removeAction': 'አስወግድ',
      'removedStudentMsg': '{name} ከዝርዝሩ ተወግዷል።',
      'failedRemoveStudentPermsMsg': 'ተማሪውን ማስወገድ አልተቻለም። እባክዎ ፈቃዶችን ያረጋግጡ።',
      'failedRemoveStudentMsg': 'ተማሪውን ማስወገድ አልተቻለም፦ {error}',
      'removeStudentMenuLabel': 'ተማሪውን አስወግድ',
      'attendanceShortTab': 'ክትትል',
      'reportShortTab': 'ሪፖርት',
      'messageShortAction': 'መልእክት',
      'attendanceLogTitle': 'የ{name} የክትትል መዝገብ',
      'noAttendanceRecordedYet': 'እስካሁን የተመዘገበ ክትትል የለም።',
      'attendanceRecordedNotifyMsg': 'ክትትል ተመዝግቧል። ወላጅ {name} እንዲያውቁት ተደርጓል።',
      'weeklyReportPostedNotifyMsg': 'ሳምንታዊ ሪፖርት ተልኳል። ወላጅ {name} እንዲያውቁት ተደርጓል።',
      'defaultAttendedOnTime': 'በሰዓቱ በክፍል ተገኝቷል',
      'weekOfDateLabel': 'የ{date} ሳምንት',
      'ustazNotesQuote': 'የኡስታዝ ማስታወሻ፦ "{notes}"',
      'absenceExcuseSubmittedMsg': 'ለ{name} የመቅረት ይቅርታ ቀርቧል። ኡስታዙ እንዲያውቁት ተደርጓል።',
      'reasonMedical': 'ሕመም / የጤና እክል',
      'reasonFamilyEmergency': 'የቤተሰብ አስቸኳይ ጉዳይ',
      'reasonSchoolExam': 'የትምህርት ቤት ፈተና',
      'reasonTravel': 'ጉዞ / ከከተማ ውጭ',
      'reasonPersonal': 'የግል ምክንያት',
      'editRemarksTitle': 'የ{name}ን ማስታወሻ አስተካክል',
      'teacherRemarksLabel': 'የመምህር ማስታወሻ',
      'failedSaveNoteMsg': 'ማስታወሻውን ማስቀመጥ አልተቻለም፦ {error}',
      'saveNoteAction': 'ማስታወሻ አስቀምጥ',
      'dailyAttendanceTitle': 'የ{name} የዕለት ክትትል',
      'statusFieldLabel': 'ሁኔታ',
      'teacherRemarksShortLabel': 'የኡስታዝ ማስታወሻ',
      'saveAndNotifyAction': 'አስቀምጥና አሳውቅ',
      'defaultSabaqSample': 'ሱራ አል-ሙልክ (1-15)',
      'defaultSabqiSample': 'ሱራ አል-ቀለም (1-20)',
      'defaultManzilSample': 'የጁዝ 29 ክለሳ',
      'defaultReportRemarks': 'ወጥ የሆነ የተጅዊድ አነባበብ።',
      'weeklyReportTitle': 'የ{name} ሳምንታዊ ሪፖርት',
      'sabaqNewLessonLabel': 'ሰበቅ (አዲስ ትምህርት)',
      'sabqiRecentRevisionLabel': 'ሰብቂ (የቅርብ ክለሳ)',
      'manzilRetentionLabel': 'መንዚል (አጠቃላይ ክለሳ)',
      'ustazEvaluationNotesLabel': 'የኡስታዝ የግምገማ ማስታወሻ',
      'failedSubmitReportMsg': 'ሪፖርቱን መላክ አልተቻለም፦ {error}',
      'submitAndNotifyAction': 'ላክና አሳውቅ',
      'defaultExcuseNote': 'ጤና ስለተሰማው በቤት ውስጥ እረፍት ያስፈልገዋል።',
      'requestExcuseTitle': 'የመቅረት ይቅርታ ጥያቄ፦ {name}',
      'dateLineLabel': 'ቀን፦ {date}',
      'reasonForAbsenceLabel': 'የመቅረት ምክንያት',
      'parentExplanationLabel': 'የወላጅ ማብራሪያ',
      'parentExplanationHint': 'ለመምህሩ የምክንያቱን ዝርዝር ያስገቡ...',
      'failedSubmitExcuseMsg': 'ይቅርታውን መላክ አልተቻለም፦ {error}',
      'cbeBankName': 'የኢትዮጵያ ንግድ ባንክ',
      'telebirrAccountLabel': 'የቴሌብር ሞባይል መለያ',
      'cbeMobileBanking': 'የንግድ ባንክ ሞባይል ባንኪንግ',
      'telebirrMobile': 'ቴሌብር ሞባይል',
      'cashDepositLabel': 'በጥሬ ገንዘብ ተቀማጭ',
      'cashSlipLabel': 'የጥሬ ገንዘብ ደረሰኝ',
      'paymentVerificationRejectedTitle': 'የክፍያ ማረጋገጫ ውድቅ ተደርጓል',
      'reuploadValidReceiptAction': 'ትክክለኛ ደረሰኝ እንደገና ይስቀሉ',
      'monthlyTuitionHeader': 'ወርሃዊ ክፍያ',
      'studentLineLabel': 'ተማሪ፦ {name}',
      'perMonthlyFeeSuffix': '/ ወርሃዊ ክፍያ',
      'verifiedApprovedByLine': 'በ{name} ተረጋግጦ ጸድቋል።',
      'receiptUploadedVerifyingMsg': 'ደረሰኙ ተስቅሏል። አስተዳደሩ ክፍያዎን እያረጋገጠ ነው።',
      'uploadReceiptScreenshotAction': 'የክፍያ ደረሰኝ ምስል ይስቀሉ',
      'noTuitionDueTitle': 'በአሁኑ ጊዜ የሚከፈል ክፍያ የለም',
      'noTuitionDueDesc': 'አስተዳደሩ ለተማሪዎ ወርሃዊ የትምህርት ክፍያ ሲልክ ደረሰኞችዎ እዚህ ይታያሉ።',
      'paymentHistoryCount': 'የክፍያ ታሪክ ({count})',
      'toReviewTab': 'ለግምገማ',
      'receiptsAwaitingReviewTitle': 'ግምገማ የሚጠብቁ ደረሰኞች ({count})',
      'actionRequiredTag': 'እርምጃ ያስፈልጋል',
      'overdueAccountsTitle': 'ዘግይተው የቆዩ ሂሳቦች ({count})',
      'pastDueTag': 'ጊዜው ያለፈበት',
      'tuitionRecordsTitle': 'የክፍያ መዝገቦች ({count})',
      'plusIssueTuition': '+ ክፍያ ላክ',
      'noTuitionIssuedTitle': 'እስካሁን የተላከ የትምህርት ክፍያ የለም',
      'noTuitionIssuedDesc': 'ወላጆች መክፈልና ደረሰኝ መስቀል እንዲችሉ ለተመዘገቡ ተማሪዎች ወርሃዊ ክፍያ ይላኩ።',
      'issueFirstTuitionAction': 'የመጀመሪያውን ወርሃዊ ክፍያ ይላኩ',
      'parentEmailLine': 'ወላጅ፦ {name} ({email})',
      'overdueUpperTag': 'ጊዜው ያለፈበት',
      'overdueAlertDispatchedMsg': 'ለ{name} የዘገየ ክፍያ ማንቂያ ተልኳል።',
      'sendAlertAction': 'ማንቂያ ላክ',
      'paymentApprovedForMsg': 'ለ{name} ክፍያ ጸድቋል።',
      'rejectAction': 'ውድቅ አድርግ',
      'approveAction': 'አጽድቅ',
      'amountLineLabel': 'መጠን፦ {amount} ብር',
      'viewReceiptAction': 'ደረሰኝ ተመልከት',
      'rejectionReasonQuote': 'ውድቅ የተደረገበት ምክንያት፦ "{reason}"',
      'noStudentsEnrolledAlertTitle': 'ምንም ተማሪዎች አልተመዘገቡም',
      'addOneStudentBeforeTuitionMsg': 'ክፍያ ከመላክዎ በፊት እባክዎ ቢያንስ አንድ ተማሪ በክፍሎች ትር ያክሉ።',
      'receiptInspectorTitle': 'የደረሰኝ መርማሪ',
      'couldNotLoadReceiptImage': 'የደረሰኙን ምስል መጫን አልተቻለም',
      'tapToZoomHint': 'ለማጉላት ይንኩ',
      'paymentSummaryHeader': 'የክፍያ ማጠቃለያ',
      'rejectWithReasonAction': 'ከምክንያት ጋር ውድቅ አድርግ',
      'receiptImageTitle': 'የደረሰኝ ምስል',
      'enterTuitionMonthError': 'እባክዎ የክፍያውን ወር ያስገቡ።',
      'enterValidTuitionAmountError': 'እባክዎ ትክክለኛ የክፍያ መጠን (> 0) ያስገቡ።',
      'tuitionIssuedForMsg': 'ለ{name} ክፍያ ተልኳል።',
      'defaultReceiptNote': 'ክፍያው በሞባይል ባንኪንግ ተከናውኗል።',
      'receiptSubmittedSuccessMsg': 'ደረሰኙ በተሳካ ሁኔታ ቀርቧል። አስተዳደሩ ያረጋግጠዋል።',
      'uploadPaymentReceiptTitle': 'የክፍያ ደረሰኝ ይስቀሉ',
      'studentMonthLine': 'ተማሪ፦ {name} ({month})',
      'amountDueLine': 'የሚከፈል መጠን፦ {amount} ብር',
      'paymentChannelLabel': 'የክፍያ መንገድ',
      'selectedFileLabel': 'የተመረጠ፦ {name}',
      'tapPickReceiptHint': 'የደረሰኝ ምስል ለመምረጥ ይንኩ',
      'tapToChangeImage': 'ምስሉን ለመቀየር ይንኩ',
      'chooseSlipFromGallery': 'ከማዕከለ-ስዕላት የክፍያ ደረሰኝ ይምረጡ',
      'transactionRefLabel': 'የግብይት መለያ / ማስታወሻ',
      'submitReceiptAction': 'ደረሰኝ ላክ',
      'defaultRejectReceiptReason': 'የተሰቀለው ምስል የደበዘዘ ስለሆነ የግብይት መለያ ቁጥሩን ማንበብ አልተቻለም። እባክዎ እንደገና ይስቀሉ።',
      'paymentRejectedSentMsg': 'ክፍያው ውድቅ ተደርጓል፤ ምክንያቱም ለ{name} ተልኳል።',
      'rejectPaymentReceiptTitle': 'የክፍያ ደረሰኝ ውድቅ አድርግ',
      'specifyRejectionReasonMsg': 'የ{name} ደረሰኝ ለምን ውድቅ እንደተደረገ ይግለጹ። ይህ ምክንያት ለወላጁ ይታያል።',
      'rejectionReasonRequiredLabel': 'ውድቅ የተደረገበት ምክንያት *',
      'rejectionReasonHint': 'ለምሳሌ፦ የደበዘዘ ምስል፣ የተሳሳተ መጠን፣ የጎደለ መለያ ቁጥር...',
      'confirmRejectionAction': 'ውድቅ ማድረግን አረጋግጥ',
      'failedSendMsg': 'መልእክቱን መላክ አልተቻለም፦ {error}',
      'micPermissionRequiredMsg': 'የድምጽ መልእክት ለመቅዳት የማይክሮፎን ፈቃድ ያስፈልጋል።',
      'couldNotStartRecordingMsg': 'መቅዳት መጀመር አልተቻለም፦ {error}',
      'voiceFileUnavailableMsg': 'የድምጽ ቅጂ ፋይሉ ከአሁን በኋላ አይገኝም።',
      'voiceExceedsLimitMsg': 'የድምጽ ቅጂው ከ25 ሜጋባይት ገደብ በላይ ነው።',
      'voiceMessageWithDuration': 'የድምጽ መልእክት ({duration})',
      'failedStopRecordingMsg': 'ቀረጻውን ማቆም አልተቻለም፦ {error}',
      'failedSendVoiceMsg': 'የድምጽ ቅጂውን መላክ አልተቻለም፦ {error}',
      'voiceUrlUnavailableMsg': 'የድምጽ መልእክት አድራሻው አይገኝም።',
      'offlineVoiceNotFoundMsg': 'ከመስመር ውጭ የተቀዳ የድምጽ ፋይል አልተገኘም።',
      'couldNotAccessVoiceMsg': 'የድምጽ መልእክቱን መክፈት አልተቻለም።',
      'errorPlayingAudioMsg': 'ድምጽ በማጫወት ላይ ስህተት ተፈጥሯል፦ {error}',
      'imageExceedsLimitMsg': 'ምስሉ ከ25 ሜጋባይት ገደብ በላይ ነው። እባክዎ ትንሽ ፋይል ይምረጡ።',
      'failedUploadImageMsg': 'ምስሉን ወደ ክላውድ ማከማቻ መስቀል አልተቻለም።',
      'failedAttachImageMsg': 'ምስሉን ማያያዝ አልተቻለም፦ {error}',
      'videoExceedsLimitMsg': 'ቪዲዮው ከ25 ሜጋባይት ገደብ በላይ ነው። እባክዎ አጭር ክሊፕ ይምረጡ።',
      'failedUploadVideoMsg': 'ቪዲዮውን ወደ ክላውድ ማከማቻ መስቀል አልተቻለም።',
      'failedAttachVideoMsg': 'ቪዲዮውን ማያያዝ አልተቻለም፦ {error}',
      'docExceedsLimitMsg': 'ሰነዱ ከ25 ሜጋባይት ገደብ በላይ ነው። እባክዎ ትንሽ ፋይል ይምረጡ።',
      'failedUploadDocMsg': 'ሰነዱን ወደ ክላውድ ማከማቻ መስቀል አልተቻለም።',
      'failedAttachDocMsg': 'ሰነዱን ማያያዝ አልተቻለም፦ {error}',
      'shareAttachmentSubtitle': 'ፎቶዎች፣ ቪዲዮዎች፣ ፋይሎች ወይም የቁርኣን ጥቅስ',
      'cameraOption': 'ካሜራ',
      'galleryOption': 'ማዕከለ-ስዕላት',
      'videoOption': 'ቪዲዮ',
      'ayahQuoteOption': 'የአንቀጽ ጥቅስ',
      'ayahKahf1810Quote': 'ሱራ አል-ካህፍ (18:10)፦ "ጌታችን ሆይ! ከአንተ ዘንድ እዝነትን ስጠን፤ ከነገራችንም ለእኛ ቅንነትን አዘጋጅልን።"',
      'openInBrowserTooltip': 'በአሳሽ ውስጥ ክፈት',
      'failedLoadImagePreview': 'የምስል ቅድመ-እይታ መጫን አልተቻለም',
      'failedDeleteMsg': 'መልእክቱን ማጥፋት አልተቻለም፦ {error}',
      'ustazDirectChannel': 'የኡስታዝ ቀጥታ መስመር',
      'parentDirectChannel': 'የወላጅ ቀጥታ መስመር',
      'centerChannel': 'የማዕከሉ መስመር',
      'directSchoolChannel': 'ቀጥተኛ የትምህርት ቤት መስመር',
      'emptyChatPrompt': 'ለመጀመር መልእክት፣ ሰነድ፣ ፎቶ ወይም የድምጽ መልእክት ይላኩ።',
      'uploadingAttachmentToCloud': 'አባሪ ፋይሉ ወደ ክላውድ በመሰቀል ላይ...',
      'recordingVoiceNoteLabel': 'የድምጽ መልእክት በመቅዳት ላይ...',
      'editedTag': 'የተስተካከለ ',
      'viewAction': 'ተመልከት',
      'videoFileFallback': 'የቪዲዮ ፋይል',
      'tapToPlayVideo': 'ቪዲዮውን ለማጫወት ይንኩ',
      'couldNotOpenDocUrl': 'የሰነዱን አድራሻ መክፈት አልተቻለም።',
      'tapToViewDownload': 'ለማየት / ለማውረድ ይንኩ',
      'enterUpdatedMsgHint': 'የተስተካከለውን መልእክት ያስገቡ...',
      'failedEditMsg': 'መልእክቱን ማስተካከል አልተቻለም፦ {error}',
      'noCirclesCreatedTitle': 'እስካሁን ክፍሎች አልተፈጠሩም',
      'createFirstCircleDesc': 'መምህራንን ለመመደብና ተማሪዎችን ለማስመዝገብ የመጀመሪያውን ክፍል ይፍጠሩ።',
      'createFirstCircleAction': 'የመጀመሪያውን ክፍል ይፍጠሩ',
      'deleteCircleTooltip': 'ክፍሉን አጥፋ',
      'deleteCircleConfirmTitle': 'ክፍሉን ያጥፉ?',
      'deleteCircleConfirmBody': '"{name}"ን ማስወገድ እንደሚፈልጉ እርግጠኛ ነዎት?',
      'removedCircleMsg': 'ክፍል "{name}" ተወግዷል።',
      'couldNotDeleteCircleMsg': 'ክፍሉን ማጥፋት አልተቻለም፦ {error}',
      'ustazNameLabel': 'ኡስታዝ፦ {name}',
      'defaultCircleSchedule': 'ዕለታዊ የቂርኣት ክፍለ ጊዜ',
      'circleCreatedSuccessMsg': 'ክፍል "{name}" በተሳካ ሁኔታ ተፈጥሯል።',
      'failedCreateCircleMsg': 'ክፍል መፍጠር አልተቻለም፦ {error}',
      'createStudyCircleTitle': 'ክፍል ይፍጠሩ',
      'halaqahNameReqLabel': 'የክፍል ስም *',
      'assignTeacherOptionalHint': 'መምህር ይመድቡ (አማራጭ)',
      'unassignedAssignLater': 'ያልተመደበ (በኋላ ይመድቡ)',
      'scheduleFieldLabel': 'መርሃ ግብር',
      'scheduleHint': 'ለምሳሌ፦ ከሰኞ-አርብ ከ10:00 - 12:00 ሰዓት',
      'curriculumFocusLabel': 'የክፍሉ ማስታወሻ / ስርዓተ ትምህርት',
      'curriculumFocusHint': 'ለምሳሌ፦ የጁዝ ዓማ ሐፍዝ እና የመኻሪጅ ክለሳ',
      'createCircleAction': 'ክፍል ፍጠር',
      'noActiveCodesTitle': 'ንቁ ኮዶች የሉም',
      'generateInviteOnboardingDesc': 'አዲስ አባላትን ለመቀበል ከላይ የመምህር ወይም የወላጅ መጋበዣ ኮድ ያመንጩ።',
      'activeCodeReadyTitle': 'ንቁ ኮድ ዝግጁ ነው',
      'liveInvitationCodesTitle': 'የቀጥታ መጋበዣ ኮዶች',
      'noInviteCodesGeneratedYet': 'እስካሁን የተፈጠሩ የመጋበዣ ኮዶች የሉም።',
      'failedGenerateCodeMsg': 'ኮድ መፍጠር አልተቻለም',
      'teacherRoleTag': 'መምህር',
      'parentRoleTag': 'ወላጅ',
      'suspendWord': 'አግድ',
      'activateWord': 'አንቃ',
      'suspendActivateConfirmTitle': '{name}ን {action}?',
      'suspendWarningMsg': 'የታገዱ ተጠቃሚዎች ወዲያውኑ ወደ መለያ እንዳይገቡና የማዕከሉን መረጃ እንዳያገኙ ይታገዳሉ።',
      'activateRestoredMsg': 'የተጠቃሚው መለያ ተመልሶ ወደ ውስጥ መግባት ይችላል።',
      'failedUpdateUserStatusMsg': 'የተጠቃሚውን ሁኔታ ማዘመን አልተቻለም፦ {error}',
      'userSuspendedMsg': '{name} ታግዷል።',
      'userReactivatedMsg': '{name} እንደገና ነቅቷል።',
      'removeUserAccountTitle': 'የተጠቃሚ መለያውን ያጥፉ?',
      'removeUserAccountBody': '"{name}"ን በቋሚነት ማጥፋት እንደሚፈልጉ እርግጠኛ ነዎት? ይህ እርምጃ ሊቀለበስ አይችልም።',
      'removePermanentlyAction': 'በቋሚነት አጥፋ',
      'failedRemoveUserMsg': 'ተጠቃሚውን ማጥፋት አልተቻለም፦ {error}',
      'failedRemoveUserSimple': 'ተጠቃሚውን ማጥፋት አልተቻለም።',
      'removedUserFromCenterMsg': '{name} ከማዕከሉ ተወግዷል።',
      'createCircleFirstMsg': 'እባክዎ መጀመሪያ ክፍል ይፍጠሩ።',
      'assignTeacherTitle': '{name}ን ይመድቡ',
      'unassignedRemoveFromCircle': 'ያልተመደበ (ከክፍሉ አስወግድ)',
      'studyCircleHalaqahLabel': 'ክፍል',
      'failedUpdateAssignmentMsg': 'የክፍል ምደባውን ማዘመን አልተቻለም፦ {error}',
      'profilePhotoUpdatedUserMsg': 'የ{name} መገለጫ ፎቶ ታድሷል።',
      'couldNotUpdatePhotoMsg': 'ፎቶውን ማዘመን አልተቻለም፦ {error}',
      'changeRoleForTitle': 'የ{name}ን ሚና ቀይር',
      'selectPermissionsPrompt': 'ለዚህ ተጠቃሚ ፈቃዶችን እና የመዳረሻ ደረጃ ይምረጡ፦',
      'superadminFullControlTitle': 'ዋና አስተዳዳሪ (ሙሉ ቁጥጥር)',
      'superadminFullControlDesc': 'ክፍያዎችን፣ የትምህርት ክፍያን እና የተጠቃሚ ሚና እድገትን ጨምሮ ሙሉ መዳረሻ',
      'adminRoleDescTitle': 'አስተዳዳሪ (የማዕከሉ አስተዳዳሪ)',
      'adminRoleDescSubtitle': 'ክፍሎች፣ ተማሪዎች፣ ክትትል፣ የቤት ሥራ (የክፍያ መዳረሻ የለም)',
      'teacherRoleDescTitle': 'መምህር (ኡስታዝ)',
      'teacherRoleDescSubtitle': 'የተመደቡ ክፍሎች፣ ክትትል እና የቂርኣት ግምገማ',
      'parentRoleDescSubtitle': 'የተገናኙ ልጆች፣ ሳምንታዊ ሪፖርቶች እና የክፍያ አፈጻጸም',
      'cannotDemoteSelfNote': 'ማሳሰቢያ፦ የራስዎን ንቁ ዋና አስተዳዳሪ መለያ ደረጃ ዝቅ ማድረግ አይችሉም።',
      'failedUpdateRoleMsg': 'ሚናውን ማዘመን አልተቻለም፦ {error}',
      'updateRoleAction': 'ሚና አዘምን',
      'onlyAdminsManageUsersMsg': 'የማዕከሉ አስተዳዳሪዎች ብቻ የተጠቃሚ መለያዎችን ማስተዳደር ይችላሉ።',
      'couldNotLoadUsersTitle': 'ተጠቃሚዎችን መጫን አልተቻለም',
      'noUsersFoundTitle': 'ምንም {role} አልተገኘም',
      'tryModifyingSearchMsg': 'የፍለጋ ቃልዎን ለማጽዳት ወይም ለመቀየር ይሞክሩ።',
      'registeredUsersAppearMsg': 'የተመዘገቡ {role} እዚህ ይታያሉ።',
      'noContactInfo': 'የመገኛ መረጃ የለም',
      'unassignedCircleLabel': 'ያልተመደበ ክፍል',
      'promoteChangeRoleAction': 'እድገት ስጥ / ሚና ቀይር',
      'assignHalaqahAction': 'ክፍሎችን መድብ',
      'reactivateAccountAction': 'መለያውን እንደገና አንቃ',
      'suspendAccountAction': 'መለያውን አግድ',
      'noMatchingInviteCodes': 'ተመሳሳይ የመጋበዣ ኮዶች የሉም',
      'noInviteCodesActive': 'ንቁ የመጋበዣ ኮዶች የሉም',
      'generateInviteTopRightHint': 'ከላይ በቀኝ በኩል ካለው አዝራር መጋበዣ ኮድ ያመንጩ።',
      'teacherRegistrationLabel': 'የመምህር ምዝገባ',
      'parentRegistrationLabel': 'የወላጅ ምዝገባ',
      'deleteInviteCodeTooltip': 'የመጋበዣ ኮድ አጥፋ',
      'failedDeleteInviteCodeMsg': 'የመጋበዣ ኮዱን ማጥፋት አልተቻለም።',
      'noticesAndActivityTitle': 'ማስታወቂያዎች እና እንቅስቃሴ',
      'circularsAndAlertsSubtitle': 'መግለጫዎችና ማንቂያዎች',
      'postShortButton': 'ለጥፍ',
      'noAlertsYetTitle': 'እስካሁን ማንቂያዎች የሉም',
      'noAlertsYetDesc': 'የዕለት ክትትል መረጃዎች፣ ሳምንታዊ ሪፖርቶች እና የክፍያ ማስታወሻዎች እዚህ ይታያሉ።',
      'markAllReadAction': 'ሁሉንም እንደተነበበ ምልክት አድርግ',
      'noNoticesFoundTitle': 'ምንም ማስታወቂያዎች አልተገኙም',
      'noNoticesFilterDesc': 'ከተመረጠው ማጣሪያ ጋር የሚዛመድ ማስታወቂያ የለም።',
      'openTuitionPaymentsAction': 'ክፍያዎችን ይክፈቱ',
      'imageUnavailableLabel': 'ምስሉ አይገኝም',
      'attachedDocumentFallback': 'የተያያዘ ሰነድ',
      'attachedFileSuccessMsg': '"{name}" በተሳካ ሁኔታ ተያይዟል።',
      'attachedPhotoSuccessMsg': 'ፎቶ "{name}" በተሳካ ሁኔታ ተያይዟል።',
      'announcementBroadcastedMsg': 'ማስታወቂያው ለሁሉም ተጠቃሚዎች በተሳካ ሁኔታ ተሰራጭቷል።',
      'broadcastCircularTitle': 'ይፋዊ መግለጫ አሰራጭ',
      'pushNoticeSubtitle': 'ለወላጆችና ለመምህራን ማሳወቂያ ይላኩ',
      'circularTitleHeader': 'የመግለጫ ርዕስ',
      'circularTitleHint': 'ለምሳሌ፦ የረመዳን የቂርኣት መርሃ ግብርና ሰዓታት',
      'messageContentHeader': 'የመልእክቱ ይዘት',
      'messageContentHint': 'ሙሉውን የመግለጫ ጽሑፍ እዚህ ይጻፉ...',
      'attachmentHeader': 'አባሪ',
      'uploadingAttachmentCloudMsg': 'አባሪው ወደ ክላውድ ማከማቻ በመሰቀል ላይ...',
      'attachedFileFallback': 'የተያያዘ ፋይል',
      'readyStatusTag': 'ዝግጁ',
      'removeAttachmentTooltip': 'አባሪውን አስወግድ',
      'attachPhotoAction': 'ፎቶ አያይዝ',
      'attachFileAction': 'ፋይል አያይዝ',
      'pinCircularLabel': 'ይህን መግለጫ በዋናው ገጽ አናት ላይ ይስኩ',
      'signInFailedMsg': 'መግባት አልተቻለም።',
      'invalidInviteCodeMsg': 'ልክ ያልሆነ የመጋበዣ ኮድ።',
      'registrationFailedMsg': 'ምዝገባው አልተቻለም።',
      'kheyrukumSupportTitle': 'የኸይሩኩም ድጋፍ',
      'supportAddressSubtitle': 'አዲስ አበባ፣ ቤቴል / ከቤቴል ሆስፒታል አጠገብ',
      'telegramOfficialLabel': 'ኦፊሴላዊ ቴሌግራም',
      'whatsappOfficialLabel': 'ኦፊሴላዊ ዋትስአፕ',
      'directPhoneSupportLabel': 'ቀጥተኛ የስልክ ድጋፍ',
      'needAssistancePrompt': 'ከማዕከሉ አስተዳደር እገዛ ይፈልጋሉ?',
      'parentEmailHint': 'parent@kheyrukum.com',
      'exampleEmailHint': 'name@example.com',
      'enterRegCodePrompt': 'በማዕከሉ አስተዳደር የተሰጠውን የምዝገባ ኮድ ያስገቡ።',
      'inviteCodeExampleHint': 'ለምሳሌ፦ ኸይሩ-1234',
      'verifiedAsRole': 'እንደ {role} ተረጋግጧል',
      'min6CharsHint': 'ቢያንስ 6 ቁምፊዎች',
      'telegramShort': 'ቴሌግራም',
      'whatsappShort': 'ዋትስአፕ',
      'contactShort': 'ያነጋግሩን',
      'beneficiaryLabel': 'ተቀባይ',
      'payerNameLabel': 'የከፋይ ስም',
      'amountShort': 'መጠን',
      'monthShort': 'ወር',
      'circleParentsGroupName': 'የ{circle} ወላጆች ቡድን',
      'halaqahNameHint': 'ምሳሌ፦ የቢላል ክፍል',
      'ustazWillMarkMsg': 'ኡስታዙ በክፍል ሰዓት ክትትልን ይመዘግባሉ።',
      'activityAlertsTab': 'የእንቅስቃሴ ማንቂያዎች',
      'announcementsTab': 'ማስታወቂያዎች',
      'allNoticesFilter': 'ሁሉም ማስታወቂያዎች',
      'attachmentsFilter': 'አባሪዎች',
      'directorRoleShort': 'ዳይሬክተር',
      'couldNotReadSelectedFileMsg': 'የተመረጠውን ፋይል ከመሣሪያው ማንበብ አልተቻለም።',
      'cloudUploadFailedMsg':
          'ወደ ደመና ማስገባት አልተቻለም። እባክዎ የኢንተርኔት ግንኙነትዎን አረጋግጠው እንደገና ይሞክሩ።',
      'failedSelectFileMsg': 'ፋይል መምረጥ አልተቻለም፦ {error}',
      'failedPickImageMsg': 'ምስል መምረጥ አልተቻለም፦ {error}',
      'provideTitleAndContentMsg': 'እባክዎ ርዕሱንም ሆነ የማስታወቂያውን ጽሑፍ ያስገቡ።',
      'broadcastFailedMsg': 'ስርጭቱ አልተሳካም። እባክዎ ግንኙነትዎን ያረጋግጡ።',
      'unableToConnectCenterServerMsg':
          'ከማዕከሉ አገልጋይ ጋር መገናኘት አልተቻለም። እባክዎ እንደገና ይሞክሩ።',
      'teacherUnassignedCircleMsg': '{name} ከክፍሉ ተነስቷል።',
      'teacherAssignedCircleMsg': '{name} በ{circle} ተመድቧል።',
      'userPromotedRoleMsg': '{name} ወደ {role} በተሳካ ሁኔታ ተሸጋግሯል።',
      'failedUploadImageToStorageMsg': 'ምስሉን ወደ ማከማቻ መጫን አልተቻለም።',
      'serverNotConnectedMsg': 'አገልጋዩ አልተገናኘም።',
      'suspendedTag': 'ታግዷል',
      'noTeachersFoundTitle': 'ምንም መምህር አልተገኘም',
      'noParentsFoundTitle': 'ምንም ወላጅ አልተገኘም',
      'noAdminsFoundTitle': 'ምንም አስተዳዳሪ አልተገኘም',
      'registeredTeachersAppearMsg': 'የተመዘገቡ መምህራን እዚህ ይታያሉ።',
      'registeredParentsAppearMsg': 'የተመዘገቡ ወላጆች እዚህ ይታያሉ።',
      'registeredAdminsAppearMsg': 'የተመዘገቡ አስተዳዳሪዎች እዚህ ይታያሉ።',
      'enterCredsMsg': 'እባክዎ የተጠቃሚ ስምዎን ወይም ኢሜይልዎን እና የይለፍ ቃልዎን ያስገቡ።',
      'suspendedInactiveMsg':
          'መለያዎ ታግዷል ወይም አይሰራም። እባክዎ የማዕከሉን አስተዳደር ያነጋግሩ።',
      'enterInviteCodeMsg': 'እባክዎ የትምህርት ቤቱን የመጋበዣ ኮድ ያስገቡ።',
      'completeAllFieldsMsg': 'እባክዎ ሁሉንም ክፍተቶች ይሙሉ።',
      'passwordMin6Msg': 'የይለፍ ቃል ቢያንስ 6 ፊደላት ወይም አኃዞች መሆን አለበት።',
      'accountCreatedVerifyEmailMsg':
          'መለያው ተፈጥሯል! ወደ ኢሜይልዎ የተላከውን የማረጋገጫ ኮድ ያስገቡ።',
      'verifyEmailOtpTitle': 'ኢሜይልዎን ያረጋግጡ',
      'verifyEmailOtpSubtitle':
          'ወደ {email} የተላከውን ባለ 6 አኃዝ የማረጋገጫ ኮድ ያስገቡ',
      'verificationCodeLabel': 'የማረጋገጫ ኮድ',
      'verificationCodeHint': '123456',
      'enterValidOtpCodeMsg':
          'እባክዎ ወደ ኢሜይልዎ የተላከውን የአኃዝ ማረጋገጫ ኮድ ያስገቡ።',
      'verifyCodeCta': 'ኮድ አረጋግጥ',
      'resendCodeCta': 'ኮድ እንደገና ላክ',
      'resendCodeInSec': 'እንደገና ላክ ({seconds}ሰ)',
      'verificationCodeSentMsg':
          'የማረጋገጫ ኮድ ተልኳል! እባክዎ የኢሜይል መልዕክት ሳጥንዎን ይመልከቱ።',
      'backToSignIn': 'ወደ መግቢያ ተመለስ',
      'emailNotVerifiedOtpMsg':
          'ኢሜይልዎ ገና አልተረጋገጠም። የማረጋገጫ ኮድዎን ያስገቡ ወይም ኮድ እንደገና ላክን ይጫኑ።',
      'waitSecondsCta': 'ይጠብቁ {seconds}ሰ...',
      'tooManyLoginAttemptsMsg':
          'ከዚህ አውታረ መረብ በጣም ብዙ የመግባት ሙከራዎች ተደርገዋል። እባክዎ ትንሽ ቆይተው እንደገና ይሞክሩ።',
      'tooManyEmailRequestsMsg':
          'የማረጋገጫ ኮድ በቅርቡ ተልኳል። ሌላ ኮድ ከመጠየቅዎ በፊት እባክዎ ይጠብቁ።',
      'invalidEmailFormatMsg': 'እባክዎ ትክክለኛ የኢሜይል አድራሻ ያስገቡ።',
      'checkSpamFolderTip':
          'በመልዕክት ሳጥንዎ ውስጥ አላገኙትም? Spam/Junk አቃፊን ይፈትሹ ወይም ኮድ እንደገና ላክን ይጫኑ።',
      'emailDeliveryFailedMsg':
          'የማረጋገጫ ኢሜይሉን አሁን መላክ አልተቻለም። እባክዎ ከትንሽ ቆይታ በኋላ ኮድ እንደገና ላክን ይጫኑ።',
      'invalidOrExpiredOtpMsg':
          'ይህ የማረጋገጫ ኮድ ልክ ያልሆነ ወይም ጊዜው ያለፈበት ነው። አዲስ ኮድ ለማግኘት እንደገና ላክን ይጫኑ።',
      'resetPasswordAdminMsg':
          'የይለፍ ቃልዎን ዳግም ለማስጀመር እባክዎ የማዕከሉን አስተዳዳሪ ወይም ኡስታዝን ያነጋግሩ።',
      'failedUploadVoiceCloudMsg': 'የድምፅ መልዕክቱን ወደ ደመና መጫን አልተቻለም።',
      'hijriEraSuffix': 'ዓ.ሂ.',
      'hijriMonth1': 'ሙሐረም',
      'hijriMonth2': 'ሰፈር',
      'hijriMonth3': 'ረቢዕ አል-አወል',
      'hijriMonth4': 'ረቢዕ አል-ሳኒ',
      'hijriMonth5': 'ጁማዳ አል-ኡላ',
      'hijriMonth6': 'ጁማዳ አል-ሳኒ',
      'hijriMonth7': 'ረጀብ',
      'hijriMonth8': 'ሻዕባን',
      'hijriMonth9': 'ረመዳን',
      'hijriMonth10': 'ሸዋል',
      'hijriMonth11': 'ዙል ቂዕዳ',
      'hijriMonth12': 'ዙል ሒጃ',
      'assalamuAlaikumUser': 'አሰላሙ አለይኩም፣ {name}',
      'quranJourneyHeader': 'የቁርኣን ጉዞ',
      'sevenDayStreakLabel': 'የ7 ቀን ሒፍዝ እና ክትትል',
      'streakDaysCount': '{count}/7 ቀናት',
      'homeworkActionShort': 'የቤት ሥራ',
      'absenceActionShort': 'ፈቃድ',
      'latestRatingLabel': 'የቅርብ ደረጃ',
      'dayLetterMon': 'ሰ',
      'dayLetterTue': 'ማ',
      'dayLetterWed': 'ረ',
      'dayLetterThu': 'ሐ',
      'dayLetterFri': 'ዓ',
      'dayLetterSat': 'ቅ',
      'dayLetterSun': 'እ',
      'metricPending': 'በመጠባበቅ ላይ',
      'metricReviewed': 'የተገመገመ',
      'metricTotal': 'ጠቅላላ',
      'newShortButton': 'አዲስ',
      'assignFirstHomeworkAction': 'የመጀመሪያ የቤት ሥራ ስጥ',
      'startNewChatAction': 'አዲስ ውይይት ጀምር',
      'createInvoiceAction': 'ደረሰኝ ፍጠር',
      'parentHomeworkCaughtUpTitle': 'ሁሉም ተጠናቋል',
      'parentHomeworkCaughtUpDesc':
          'ማሻአላህ! ሁሉንም ጨርሰዋል። ከኡስታዝዎ የሚላኩ አዳዲስ የቤት ሥራዎች እዚህ ይታያሉ።',
      'parentMessagesEmptyDesc':
          'የልጅዎን ኡስታዝ ወይም የማዕከሉን ዳይሬክተር በቀጥታ ለማነጋገር ከላይ ያሉትን አዝራሮች ይጠቀሙ።',
      'recitationStudioTitle': 'የቁርኣን ንባብ ስቱዲዮ',
      'recitationStudioSubtitle':
          'አማራጭ፦ ኡስታዝዎ እንዲያዳምጡት አጭር የንባብ ድምፅ ይቅረጹ',
      'tapToRecordRecitation': 'ንባብ ቅረጽ',
      'recordingInProgress': 'ንባብ በመቀረጽ ላይ...',
      'stopRecordingAction': 'አቁም',
      'previewRecitationAction': 'ንባቡን አዳምጥ',
      'reRecordAction': 'እንደገና ቅረጽ',
      'recitationAttachedBadge': 'የድምፅ ንባብ ተያይዟል',
      'listenToRecitationTitle': 'የተማሪው የንባብ ቅጂ',
      'ratingMaqbool': 'መቅቡል',
      'currencyCode': 'ብር',
      'centerDirectorFallback': 'የማዕከሉ ዳይሬክተር',
      'photoPreviewLabel': 'ፎቶ',
      'voicePreviewLabel': 'የድምጽ መልእክት',
      'documentPreviewLabel': 'ሰነድ',
      'editPaymentChannelsAction': 'ሂሳቦችን አርትዕ',
      'editPaymentChannelsTitle': 'የማዕከሉን የክፍያ ሂሳቦች ያርትዑ',
      'paymentChannelsSavedMsg': 'የማዕከሉ የክፍያ ሂሳቦች ተዘምነዋል።',
      'saveAccountsAction': 'ሂሳቦችን አስቀምጥ',
      'rosterSummaryMetrics': '{students} ተማሪዎች • {circles} ክፍሎች • {present} ዛሬ የተገኙ',
      'searchStudentsOrParentsHint': 'ተማሪዎችን ወይም ወላጆችን ይፈልጉ...',
      'ageYearsShort': '{age} ዓመት',
      'noRecitationLoggedYet': 'እስካሁን የተመዘገበ ንባብ የለም',
      'logHifzAction': 'ሒፍዝ መዝግብ',
      'messageParentTooltip': 'ወላጅን ያነጋግሩ',
      'studentOverviewTitle': 'የተማሪ አጠቃላይ መረጃ',
      'latestRecitationLabel': 'የቅርብ ንባብ',
      'notMarkedYetLabel': 'ገና አልተመዘገበም',
      'assalamuAlaikumGreeting': 'አሰላሙ አለይኩም፣',
      'quickActionBroadcastShort': 'ማስታወቂያ ላክ',
      'quickActionInviteShort': 'አዲስ የመግቢያ ኮድ',
      'quickActionEnrollShort': 'ተማሪ መዝግብ',
      'quickActionClassesShort': 'ክፍሎችን አስተዳድር',
      'quickActionIssueBillShort': 'አዲስ ወርሃዊ ክፍያ',
      'quickActionNotifyOverdueShort': 'ያልከፈሉትን አሳውቅ',
      'noParentLinkedLabel': 'የተገናኘ ወላጅ የለም',
      'linkParentCta': '+ ወላጅ አገናኝ',
      'newClassAction': '+ አዲስ ክፍል',
      'noMessagesYetPreview': 'እስካሁን መልዕክቶች የሉም',
      'manageClassesShort': 'አስተዳድር',
      'editChatAction': 'ውይይት አርትዕ',
      'deleteChatAction': 'ውይይት አጥፋ',
      'editChatTitle': 'ውይይትን አርትዕ',
      'chatNameLabel': 'የውይይት ስም',
      'pinChatLabel': 'ከላይ ሰካ',
      'deleteChatConfirmTitle': 'ውይይቱ ይጥፋ?',
      'deleteChatConfirmDesc':
          'ይህ ውይይቱን እና ሁሉንም መልዕክቶቹን ለሁሉም ሰው በቋሚነት ያጠፋል።',
      'chatUpdatedMsg': 'ውይይቱ ተዘምኗል',
      'chatDeletedMsg': 'ውይይቱ ጠፍቷል',
      'editAnnouncementAction': 'ማስታወቂያ አርትዕ',
      'deleteAnnouncementAction': 'ማስታወቂያ አጥፋ',
      'deleteAnnouncementConfirmTitle': 'ማስታወቂያው ይጥፋ?',
      'deleteAnnouncementConfirmDesc':
          'ይህ ማስታወቂያ ለሁሉም ተጠቃሚዎች በቋሚነት ይጠፋል።',
      'announcementUpdatedMsg': 'ማስታወቂያው ተዘምኗል',
      'announcementDeletedMsg': 'ማስታወቂያው ጠፍቷል',
      'saveChanges': 'ለውጦችን አስቀምጥ',
      'offlineActionRequiredMsg': 'ለዚህ እርምጃ የኢንተርኔት ግንኙነት ያስፈልጋል።',
      'actionFailedMsg': 'እርምጃው አልተሳካም። እባክዎ እንደገና ይሞክሩ።',
      'navPayments': 'ክፍያዎች',
      'homeworkOversightSubtitle': 'የቤት ሥራዎችን እና የተማሪ ማስረከቢያዎችን ይገምግሙ',
      'tuitionOverviewHeader': 'የክፍያ አጠቃላይ ዕይታ',
      'bankAccountsTitle': 'የባንክ ሂሳቦች',
      'sendRemindersShort': 'ማሳሰቢያ ላክ',
      'issueFeeSubtitle': 'ወርሃዊ ክፍያ ፍጠር',
      'sendRemindersSubtitle': 'ወላጆችን አሳውቅ',
      'addBankAccountAction': 'የባንክ ሂሳብ ጨምር',
      'bankNameLabel': 'የባንክ / ዋሌት ስም',
      'bankNameHint': 'ምሳሌ፡ አዋሽ ባንክ፣ ዳሽን ባንክ',
      'accountNumberLabel': 'የሂሳብ ቁጥር',
      'accountNumberHint': 'ምሳሌ፡ 01320012345678',
      'atLeastOneBankRequiredMsg':
          'ቢያንስ አንድ ባንክ ከስም እና ከሂሳብ ቁጥር ጋር ያስገቡ።',
      'removeBankTooltip': 'ባንክ አስወግድ',
      'unableToOpenChatMsg': 'ውይይቱን አሁን መክፈት አልተቻለም። እባክዎ እንደገና ይሞክሩ።',
      'searchParentChatsHint': 'ከኡስታዝ ወይም ከዳይሬክተር ጋር ያሉ መልዕክቶችን ይፈልጉ...',
      'pendingDuesTitle': 'ያልተከፈሉ ክፍያዎች ({count})',
      'tapInvoiceToPayHint': 'ለመክፈል ደረሰኙን ይንኩ',
      'selectedForPaymentTag': 'ተመርጧል',
      'copiedShortAction': 'ተቀድቷል',
      'juzSurahProgressCount': 'ሱራ {current}/{total}',
      'todayShortLabel': 'ዛሬ',
      'unableToSendMessageMsg': 'መልዕክቱን መላክ አልተቻለም። እባክዎ እንደገና ይሞክሩ።',
      'navAttendance': 'መገኘት',
      'ethMonth1': 'መስከረም',
      'ethMonth2': 'ጥቅምት',
      'ethMonth3': 'ኅዳር',
      'ethMonth4': 'ታኅሣሥ',
      'ethMonth5': 'ጥር',
      'ethMonth6': 'የካቲት',
      'ethMonth7': 'መጋቢት',
      'ethMonth8': 'ሚያዝያ',
      'ethMonth9': 'ግንቦት',
      'ethMonth10': 'ሰኔ',
      'ethMonth11': 'ሐምሌ',
      'ethMonth12': 'ነሐሴ',
      'ethMonth13': 'ጳጉሜ',
      'ethEraSuffix': 'ዓ.ም',
      'gregorianCalendarLabel': 'ግሪጎሪያን',
      'ethiopianCalendarLabel': 'ኢትዮጵያ',
      'monthLabel': 'ወር',
      'yearLabel': 'ዓመት',
      'dayLabel': 'ቀን',
      'dueDateShortLabel': 'የመጨረሻ ቀን',
      'enrollmentStartDateLabel': 'የተመዘገበበት ቀን',
      'amountEtbLabel': 'ወርሃዊ ክፍያ (ETB)',
      'sponsorshipStatusTitle': 'ስፖንሰርሺፕ እና የክፍያ ደረጃ',
      'sponsorshipTierLabel': 'የክፍያ አይነት',
      'regularTuitionLabel': 'መደበኛ ክፍያ',
      'partialSponsorshipLabel': 'ከፊል ስፖንሰር',
      'fullSponsorshipLabel': 'ሙሉ ስፖንሰር',
      'fullSponsorshipExplain': 'ሙሉ ስፖንሰር ያላቸው ተማሪዎች 0 ETB ይከፍላሉ፤ ለወላጆችም የመክፈያ ቁልፍ አይታይም።',
      'sponsoredStudentBannerDesc': 'ይህ ተማሪ ሙሉ በሙሉ ስፖንሰር የተደረገ ነው። ወርሃዊ ክፍያ ወይም ደረሰኝ መላክ አያስፈልግም።',
      'partialPayableSuffix': 'የሚከፈለው (ከፊል ስፖንሰር)',
      'partialSponsorshipBreakdown': 'ሙሉ {base} • ስፖንሰር -{sponsored}',
      'includesRegistrationBadge': 'የምዝገባ ክፍያ {fee} ያካትታል',
      'sponsoredCoverageLabel': 'ስፖንሰር የተሸፈነ (ETB)',
      'includeRegistrationFeeLabel': 'የምዝገባ ክፍያ ያካትቱ (አዲስ ተማሪ)',
      'registrationFeeAmountLabel': 'የምዝገባ ክፍያ (ETB)',
      'registrationFeeShortTag': 'የምዝገባ ክፍያ',
      'parentPaysNetLabel': 'ወላጅ የሚከፍለው',
      'saveSponsorshipAction': 'ስፖንሰርሺፕ አስቀምጥ',
      'studentMarkedSponsoredMsg': '{name} እንደ ሙሉ ስፖንሰር ተመዝግቧል።',
      'invalidPartialSponsorError': 'የስፖንሰር መጠን ከ0 በላይ እና ከመደበኛው ክፍያ በታች መሆን አለበት።',
      'teacherAttendanceHeader': 'የመምህር ፈረቃ መገኘት',
      'teacherAttendanceTitle': 'የመምህራን መገኘት',
      'teacherAttendanceSubtitle': 'ዕለታዊ መገኘትን ያጽድቁ እና ሪፖርቶችን ይመልከቱ',
      'teacherAttendanceLoggedMsg': 'የመገኘት መግቢያ ለማጽደቅ ቀርቧል።',
      'teacherAttendanceReviewedMsg': '{name} እንደ {status} ተመዝግቧል።',
      'teacherAttendanceStatus_pending': 'በመጠባበቅ ላይ',
      'teacherAttendanceStatus_present': 'ተገኝቷል',
      'teacherAttendanceStatus_late': 'ዘግይቷል',
      'teacherAttendanceStatus_absent': 'አልተገኘም',
      'teacherAttendanceStatus_excused': 'በፈቃድ',
      'teacherAttendanceStatus_rejected': 'ውድቅ ተደርጓል',
      'pendingApprovalShort': 'ማጽደቅ ይጠብቃል',
      'todayShiftsTitle': 'የዛሬ ፈረቃዎች',
      'addAfternoonShiftAction': 'የከሰዓት መግቢያ መዝግብ',
      'recordsCountMeta': '{count} መዝገቦች',
      'noTeacherAttendanceYetTitle': 'የተመዘገበ መገኘት የለም',
      'noTeacherAttendanceYetDesc': 'የዕለት ተዕለት የጠዋትና የከሰዓት መገኘትዎ ሲገባ እዚህ ይታያል።',
      'noAdminTeacherAttendanceDesc': 'ለዚህ ቀን እና ማጣሪያ የተገኘ የመምህራን መዝገብ የለም።',
      'afternoonShiftLabel': 'ከሰዓት',
      'morningShiftLabel': 'ጠዋት',
      'allShiftsLabel': 'ሁሉም ፈረቃዎች',
      'shiftLabel': 'ፈረቃ',
      'checkedInAtTime': '{time} ላይ ገብቷል',
      'logAttendanceAction': 'አሁን መግቢያ መዝግብ',
      'teacherClassesCountTag': '{count} ክፍሎች',
      'dailyReviewTab': 'ዕለታዊ ግምገማ',
      'reportsTab': 'ሪፖርቶች',
      'weeklyReportTab': 'ሳምንታዊ',
      'monthlyReportTab': 'ወርሃዊ',
      'notCheckedInSectionTitle': 'እስካሁን ያልገቡ',
      'attendanceRateShort': 'የመገኘት መጠን',
      'avgCheckInMeta': 'አማካይ {time} • ጠ: {m} • ከ: {a}',
      'editClassTitle': 'ክፍል አርትዕ',
      'saveChangesAction': 'ለውጦችን አስቀምጥ',
      'classUpdatedSuccessMsg': 'ክፍሉ በተሳካ ሁኔታ ተዘምኗል።',
      'selectClassesPrompt': 'ለዚህ መምህር አንድ ወይም ከዚያ በላይ ክፍሎችን ይምረጡ፦',
      'studentBackgroundSection': 'የተማሪ መኖሪያ እና የትምህርት ሁኔታ',
      'studentCityLabel': 'ከተማ',
      'studentCityHint': 'ምሳሌ፦ አዲስ አበባ',
      'studentWoredaLabel': 'ወረዳ / ክፍለ ከተማ',
      'studentWoredaHint': 'ምሳሌ፦ ወረዳ 04',
      'educationStatusLabel': 'የትምህርት ደረጃ',
      'educationStatusHint': 'ምሳሌ፦ 5ኛ ክፍል፣ ሁለተኛ ደረጃ፣ ሙሉ ጊዜ ሒፍዝ',
      'eduPresetKg': 'መዋዕለ ሕፃናት',
      'eduPresetElementary': 'አንደኛ ደረጃ (1-8)',
      'eduPresetMiddle': 'ክፍል 5-8',
      'eduPresetHighSchool': 'ሁለተኛ ደረጃ',
      'eduPresetUniversity': 'ዩኒቨርሲቲ',
      'eduPresetFullTimeHifz': 'ሙሉ ጊዜ ሒፍዝ',
      'notSpecifiedLabel': 'አልተገለጸም',
      'juzNumber': 'ጁዝ {juz}',
      'logHifzDialogTitle': 'ሒፍዝ መዝግብ — {name}',
      'hifzSessionTypeLabel': 'የንባብ ክፍለ ጊዜ አይነት',
      'hifzTypeSabaq': 'ሰበቅ (አዲስ)',
      'hifzTypeSabqi': 'ሰብቂ (የቅርብ ክለሳ)',
      'hifzTypeManzil': 'መንዚል (ክለሳ)',
      'mistakesCountLabel': 'ስህተቶች',
      'tajweedNotesOptionalLabel': 'የተጅዊድ ማስታወሻ (አማራጭ)',
      'tajweedNotesHint': 'ምሳሌ፦ ጥሩ መኻሪጅ፣ የመድ ሕጎችን ይከልሱ',
      'hifzLoggedSuccessMsg': 'የ{name} ሒፍዝ መዝገብ ተቀምጧል።',
      'failedLogHifzMsg': 'የሒፍዝ መዝገብ ማስቀመጥ አልተቻለም፦ {error}',
      'ayahRangeSummary': 'አያህ {from}-{to}',
      'mistakesBadgeCount': '{count} ስህተቶች',
      'fullStudentReportTitle': 'ሙሉ የተማሪ ሁኔታ ሪፖርት',
      'viewFullReportAction': 'ሙሉ ሪፖርት',
      'studentProfileBackgroundTitle': 'የተማሪ ዳራ እና ምዝገባ',
      'hifzLogTab': 'የሒፍዝ መዝገብ',
      'hifzSessionsCountLabel': 'የሒፍዝ መዝገቦች',
      'noHifzLogsYetTitle': 'እስካሁን የሒፍዝ መዝገቦች የሉም',
      'noHifzLogsYetDesc': 'በመምህራን የሚመዘገቡ ዕለታዊ የሰበቅ፣ የሰብቂ እና የመንዚል መዝገቦች እዚህ ይታያሉ።',
      'noWeeklyReportsYetDesc': 'ለዚህ ተማሪ እስካሁን ሳምንታዊ ሪፖርቶች አልተላኩም።',
      'last7DaysFilter': 'ያለፉት 7 ቀናት',
      'last30DaysFilter': 'ያለፉት 30 ቀናት',
      'allTimeFilter': 'ሁሉም ጊዜ',
      'markedByTeacherMeta': 'በ{name} የተመዘገበ',
      'totalMistakesMeta': 'ጠቅላላ ስህተቶች፦ {count}',
    },
  };

  String translate(String key) {
    final lang = locale.languageCode;
    return _localizedValues[lang]?[key] ??
        _localizedValues['en']?[key] ??
        key;
  }

  // General & Common
  String get appName => translate('appName');
  String get greeting => translate('greeting');
  String get save => translate('save');
  String get cancel => translate('cancel');
  String get delete => translate('delete');
  String get confirm => translate('confirm');
  String get close => translate('close');
  String get retry => translate('retry');
  String get search => translate('search');
  String get live => translate('live');
  String get all => translate('all');
  String get pending => translate('pending');
  String get submitted => translate('submitted');
  String get approved => translate('approved');
  String get rejected => translate('rejected');
  String get overdue => translate('overdue');
  String get none => translate('none');
  String get viewAll => translate('viewAll');
  String get post => translate('post');
  String get optional => translate('optional');
  String get submit => translate('submit');
  String get create => translate('create');
  String get edit => translate('edit');
  String get update => translate('update');
  String get loading => translate('loading');
  String get copiedToClipboard => translate('copiedToClipboard');
  String get today => translate('today');
  String get yesterday => translate('yesterday');
  String get now => translate('now');

  // Navigation
  String get navHome => translate('navHome');
  String get navCircles => translate('navCircles');
  String get navMessages => translate('navMessages');
  String get navResources => translate('navResources');
  String get navHomework => translate('navHomework');
  String get navPayments => translate('navPayments');
  String get navAttendance => translate('navAttendance');
  String get navMore => translate('navMore');

  // Roles
  String get roleSuperadmin => translate('roleSuperadmin');
  String get roleAdmin => translate('roleAdmin');
  String get roleTeacher => translate('roleTeacher');
  String get roleParent => translate('roleParent');
  String get roleStudent => translate('roleStudent');

  // Auth
  String get welcomeBack => translate('welcomeBack');
  String get signInToAccount => translate('signInToAccount');
  String get createAccount => translate('createAccount');
  String get haveInviteCode => translate('haveInviteCode');
  String get signIn => translate('signIn');
  String get signUp => translate('signUp');
  String get email => translate('email');
  String get password => translate('password');
  String get forgotPassword => translate('forgotPassword');
  String get resetPassword => translate('resetPassword');
  String get enterEmailAndPassword => translate('enterEmailAndPassword');
  String get invitationCode => translate('invitationCode');
  String get joinWithCode => translate('joinWithCode');
  String get loadingPortal => translate('loadingPortal');

  // Dashboard & Overview
  String get academyOverview => translate('academyOverview');
  String get quickActions => translate('quickActions');
  String get schoolAnnouncements => translate('schoolAnnouncements');
  String get officialCirculars => translate('officialCirculars');
  String get studentsCount => translate('studentsCount');
  String get circlesCount => translate('circlesCount');
  String get ustazsCount => translate('ustazsCount');
  String get postNotice => translate('postNotice');
  String get inviteCodes => translate('inviteCodes');
  String get addStudent => translate('addStudent');
  String get studyCircles => translate('studyCircles');
  String get centerManagement => translate('centerManagement');
  String get dailyHifzSummary => translate('dailyHifzSummary');

  // Student Enrollment
  String get enrollStudent => translate('enrollStudent');
  String get studentFullName => translate('studentFullName');
  String get studentAge => translate('studentAge');
  String get studentPhoto => translate('studentPhoto');
  String get assignedCircle => translate('assignedCircle');
  String get parentLinkage => translate('parentLinkage');
  String get startingMilestone => translate('startingMilestone');
  String get juzLabel => translate('juzLabel');
  String get surahLabel => translate('surahLabel');
  String get parentEmailOptional => translate('parentEmailOptional');

  // User Management
  String get userManagement => translate('userManagement');
  String get teachersTab => translate('teachersTab');
  String get parentsTab => translate('parentsTab');
  String get adminsTab => translate('adminsTab');
  String get invitesTab => translate('invitesTab');
  String get promoteUser => translate('promoteUser');
  String get suspendUser => translate('suspendUser');
  String get reactivateUser => translate('reactivateUser');
  String get removeUser => translate('removeUser');
  String get updatePhoto => translate('updatePhoto');
  String get activeStatus => translate('activeStatus');
  String get suspendedStatus => translate('suspendedStatus');

  // Fees & Payments
  String get tuitionAndFees => translate('tuitionAndFees');
  String get issueFee => translate('issueFee');
  String get feeStartDate => translate('feeStartDate');
  String get feeAmount => translate('feeAmount');
  String get feeMonth => translate('feeMonth');
  String get monthlyFeeReminder => translate('monthlyFeeReminder');
  String get uploadReceipt => translate('uploadReceipt');
  String get receiptProof => translate('receiptProof');
  String get verifyReceipt => translate('verifyReceipt');
  String get approvePayment => translate('approvePayment');
  String get rejectPayment => translate('rejectPayment');
  String get accessRestrictedFees => translate('accessRestrictedFees');
  String get sendMonthlyReminders => translate('sendMonthlyReminders');
  String get allPayments => translate('allPayments');
  String get pendingReview => translate('pendingReview');
  String get collectedTotal => translate('collectedTotal');
  String get markAsPaid => translate('markAsPaid');
  String get accountNumber => translate('accountNumber');
  String get schoolPaymentDetails => translate('schoolPaymentDetails');

  // Messaging & Chat
  String get messagesSubtitleAdmin => translate('messagesSubtitleAdmin');
  String get messagesSubtitleTeacher => translate('messagesSubtitleTeacher');
  String get messagesSubtitleParent => translate('messagesSubtitleParent');
  String get searchChatsHint => translate('searchChatsHint');
  String get ustazDirect => translate('ustazDirect');
  String get directorDirect => translate('directorDirect');
  String get classParents => translate('classParents');
  String get allContacts => translate('allContacts');
  String get noConversationsYet => translate('noConversationsYet');
  String get noChatsMatching => translate('noChatsMatching');
  String get startNewChat => translate('startNewChat');
  String get clearSearch => translate('clearSearch');
  String get loadingConversations => translate('loadingConversations');
  String get couldNotLoadMessages => translate('couldNotLoadMessages');
  String get newChat => translate('newChat');
  String get chooseContactSubtitle => translate('chooseContactSubtitle');
  String get filterContactsHint => translate('filterContactsHint');
  String get noContactsAvailable => translate('noContactsAvailable');
  String get writeMessageHint => translate('writeMessageHint');
  String get holdMicHint => translate('holdMicHint');
  String get deleteMessage => translate('deleteMessage');
  String get deleteMessageConfirm => translate('deleteMessageConfirm');
  String get editMessage => translate('editMessage');
  String get copyMessageText => translate('copyMessageText');
  String get shareAttachment => translate('shareAttachment');
  String get voiceMessage => translate('voiceMessage');
  String get photoAttachment => translate('photoAttachment');
  String get documentAttachment => translate('documentAttachment');

  // Students, Attendance & Homework
  String get studentRoster => translate('studentRoster');
  String get dailyAttendance => translate('dailyAttendance');
  String get present => translate('present');
  String get lateStatus => translate('lateStatus');
  String get absent => translate('absent');
  String get excused => translate('excused');
  String get weeklyReport => translate('weeklyReport');
  String get weeklyReports => translate('weeklyReports');
  String get requestExcuse => translate('requestExcuse');
  String get submitExcuse => translate('submitExcuse');
  String get approveAndExcuse => translate('approveAndExcuse');
  String get decline => translate('decline');
  String get markAllPresent => translate('markAllPresent');
  String get sabaq => translate('sabaq');
  String get sabqi => translate('sabqi');
  String get manzil => translate('manzil');
  String get tajweedEvaluation => translate('tajweedEvaluation');
  String get assignedHomework => translate('assignedHomework');
  String get assignHomework => translate('assignHomework');
  String get practiceAtHome => translate('practiceAtHome');
  String get confirmPractice => translate('confirmPractice');
  String get endorseSubmission => translate('endorseSubmission');
  String get submitEndorsement => translate('submitEndorsement');
  String get createHalaqahCircle => translate('createHalaqahCircle');
  String get manageCircles => translate('manageCircles');

  // Announcements & Invites
  String get schoolCirculars => translate('schoolCirculars');
  String get postAnnouncement => translate('postAnnouncement');
  String get targetAudience => translate('targetAudience');
  String get everyone => translate('everyone');
  String get teachersOnly => translate('teachersOnly');
  String get parentsOnly => translate('parentsOnly');
  String get urgentNotice => translate('urgentNotice');
  String get generateInviteCode => translate('generateInviteCode');
  String get selectRole => translate('selectRole');

  // Settings & Account Management
  String get portalSettings => translate('portalSettings');
  String get portalSettingsSubtitle => translate('portalSettingsSubtitle');
  String get appearance => translate('appearance');
  String get language => translate('language');
  String get warmSanctuary => translate('warmSanctuary');
  String get emeraldNight => translate('emeraldNight');
  String get systemTheme => translate('systemTheme');
  String get daylightIvory => translate('daylightIvory');
  String get midnightPine => translate('midnightPine');
  String get systemAuto => translate('systemAuto');
  String get accountAndSecurity => translate('accountAndSecurity');
  String get editProfile => translate('editProfile');
  String get editNameAndPhone => translate('editNameAndPhone');
  String get fullName => translate('fullName');
  String get phoneOptional => translate('phoneOptional');
  String get emailAddress => translate('emailAddress');
  String get changePassword => translate('changePassword');
  String get newPassword => translate('newPassword');
  String get confirmPassword => translate('confirmPassword');
  String get passwordsDoNotMatch => translate('passwordsDoNotMatch');
  String get passwordTooShort => translate('passwordTooShort');
  String get passwordUpdated => translate('passwordUpdated');
  String get profileUpdated => translate('profileUpdated');
  String get profilePhotoUpdated => translate('profilePhotoUpdated');
  String get profilePhotoRemoved => translate('profilePhotoRemoved');
  String get chooseFromGallery => translate('chooseFromGallery');
  String get takePhoto => translate('takePhoto');
  String get removePhoto => translate('removePhoto');
  String get notifications => translate('notifications');
  String get notificationsEnabled => translate('notificationsEnabled');
  String get notificationsDisabled => translate('notificationsDisabled');
  String get enableNotifications => translate('enableNotifications');
  String get aboutApp => translate('aboutApp');
  String get appVersion => translate('appVersion');
  String get signOut => translate('signOut');
  String get signOutConfirm => translate('signOutConfirm');

  // Offline-First & Auto-Sync
  String get offlineModeViewingSaved => translate('offlineModeViewingSaved');
  String get offlinePendingChanges => translate('offlinePendingChanges');
  String get offlineWillSync => translate('offlineWillSync');
  String get syncingPendingChanges => translate('syncingPendingChanges');
  String get failedSyncTapToReview => translate('failedSyncTapToReview');
  String get allChangesSynced => translate('allChangesSynced');
  String get syncAndOfflineStorage => translate('syncAndOfflineStorage');
  String get syncQueueSubtitle => translate('syncQueueSubtitle');
  String get syncNow => translate('syncNow');
  String get retryAll => translate('retryAll');
  String get discard => translate('discard');
  String get noPendingChanges => translate('noPendingChanges');
  String get allCaughtUpMessage => translate('allCaughtUpMessage');
  String get lastSynced => translate('lastSynced');
  String get neverSynced => translate('neverSynced');
  String get statusOnline => translate('statusOnline');
  String get statusOffline => translate('statusOffline');
  String get internetRequiredAction => translate('internetRequiredAction');
  String get signOutUnsyncedWarning => translate('signOutUnsyncedWarning');
  String get savedOfflineQueued => translate('savedOfflineQueued');
  String get syncingStatus => translate('syncingStatus');
  String get openStatus => translate('openStatus');

  String formatCurrency(num amount, {int decimals = 0}) =>
      '${amount.toStringAsFixed(decimals)} ${translate('currencyCode')}';

  String tr(String key, [Map<String, String> args = const {}]) {
    var result = translate(key);
    if (args.isNotEmpty) {
      args.forEach((k, v) {
        result = result.replaceAll('{$k}', v);
      });
    }
    return result;
  }

  /// Localized role badge label across Superadmin / Director / Ustaz / Group / Parent / Student.
  String localizedRoleBadge(String role) {
    switch (role.trim().toLowerCase()) {
      case 'superadmin':
        return roleSuperadmin;
      case 'admin':
      case 'director':
        return roleAdmin;
      case 'teacher':
      case 'ustaz':
        return roleTeacher;
      case 'group':
        return roleGroup;
      case 'parent':
        return roleParent;
      case 'student':
        return roleStudent;
      default:
        return roleParent;
    }
  }

  /// Localized student gender ('male' | 'female'), or null when unspecified.
  String? localizedGender(String? gender) {
    switch (gender?.trim().toLowerCase()) {
      case 'male':
        return male;
      case 'female':
        return female;
      default:
        return null;
    }
  }

  /// Localized attendance status label.
  String localizedAttendanceStatus(String status) {
    switch (status.trim().toLowerCase()) {
      case 'present':
        return present;
      case 'late':
        return lateStatus;
      case 'absent':
        return absent;
      case 'excused':
        return excused;
      case 'unrecorded':
        return unrecordedStatus;
      default:
        return status.toUpperCase();
    }
  }

  /// Localized excuse reason label.
  String localizedAbsenceReason(String reason) {
    switch (reason.trim()) {
      case 'illness':
        return reasonMedical;
      case 'family_emergency':
        return reasonFamilyEmergency;
      case 'school_exam':
        return reasonSchoolExam;
      case 'travel':
        return reasonTravel;
      default:
        return reasonPersonal;
    }
  }

  /// Localized Tajweed rating label (maps stored DB English/bilingual string or key).
  String localizedTajweedRating(String rating) {
    switch (rating.trim()) {
      case 'Excellent':
      case 'Mumtaz (ممتاز)':
        return ratingExcellent;
      case 'Very Good':
      case 'Jayyid Jiddan (جيد جداً)':
        return ratingVeryGood;
      case 'Good':
      case 'Jayyid (جيد)':
        return ratingGood;
      case 'Needs Revision':
      case 'Needs Revision (يحتاج مراجعة)':
        return ratingNeedsRevision;
      default:
        return rating;
    }
  }

  /// Relative feed timestamp (Just now, 5m ago, 2h ago, Yesterday, or localized month/day).
  String formatRelativeDate(DateTime dt) {
    const monthsEn = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    const monthsAr = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
    ];
    const monthsAm = [
      'ጃን', 'ፌብ', 'ማር', 'ኤፕ', 'ሜይ', 'ጁን',
      'ጁላ', 'ኦገ', 'ሴፕ', 'ኦክ', 'ኖቬ', 'ዲሴ',
    ];
    final current = DateTime.now();
    final diff = current.difference(dt);
    if (diff.inMinutes < 1) return justNow;
    if (diff.inMinutes < 60) {
      return tr('minutesAgo', {'count': '${diff.inMinutes}'});
    }
    if (diff.inHours < 24 && current.day == dt.day) {
      return tr('hoursAgo', {'count': '${diff.inHours}'});
    }
    final yesterdayDt = current.subtract(const Duration(days: 1));
    if (dt.year == yesterdayDt.year &&
        dt.month == yesterdayDt.month &&
        dt.day == yesterdayDt.day) {
      return yesterday;
    }
    final months = switch (locale.languageCode) {
      'ar' => monthsAr,
      'am' => monthsAm,
      _ => monthsEn,
    };
    return '${months[dt.month - 1]} ${dt.day}';
  }

  /// Localized Today header banner date (e.g. Mon, Nov 24 / الإثنين، نوفمبر 24 / ሰኞ، ኖቬ 24).
  String formatTodayDateBanner() {
    const weekdaysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const weekdaysAr = [
      'الإثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد',
    ];
    const weekdaysAm = ['ሰኞ', 'ማክሰኞ', 'ረቡዕ', 'ሐሙስ', 'ዓርብ', 'ቅዳሜ', 'እሑድ'];
    const monthsEn = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    const monthsAr = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
    ];
    const monthsAm = [
      'ጃን', 'ፌብ', 'ማር', 'ኤፕ', 'ሜይ', 'ጁን',
      'ጁላ', 'ኦገ', 'ሴፕ', 'ኦክ', 'ኖቬ', 'ዲሴ',
    ];
    final current = DateTime.now();
    final weekdays = switch (locale.languageCode) {
      'ar' => weekdaysAr,
      'am' => weekdaysAm,
      _ => weekdaysEn,
    };
    final months = switch (locale.languageCode) {
      'ar' => monthsAr,
      'am' => monthsAm,
      _ => monthsEn,
    };
    return '${weekdays[current.weekday - 1]}, ${months[current.month - 1]} ${current.day}';
  }

  /// Localized chat list timestamp (Now, 5m, 4:30 PM/ص/ከሰዓት, Yesterday, M/D).
  String formatChatTimestamp(DateTime dt) {
    final localDt = dt.toLocal();
    final nowDt = DateTime.now();
    final diff = nowDt.difference(localDt);
    if (diff.inMinutes >= 0 && diff.inMinutes < 1) return now;
    if (diff.inHours >= 0 && diff.inHours < 1) {
      return tr('minutesShort', {'count': '${diff.inMinutes}'});
    }
    final isSameDay = localDt.year == nowDt.year &&
        localDt.month == nowDt.month &&
        localDt.day == nowDt.day;
    if (isSameDay) {
      final hour = localDt.hour > 12
          ? localDt.hour - 12
          : (localDt.hour == 0 ? 12 : localDt.hour);
      final min = localDt.minute.toString().padLeft(2, '0');
      final ampm = localDt.hour >= 12 ? pmLabel : amLabel;
      return '$hour:$min $ampm';
    }
    final yesterdayDt = nowDt.subtract(const Duration(days: 1));
    final isYesterday = localDt.year == yesterdayDt.year &&
        localDt.month == yesterdayDt.month &&
        localDt.day == yesterdayDt.day;
    if (isYesterday) return yesterday;
    return '${localDt.month}/${localDt.day}';
  }

  // Student Gender & Polish Getters
  String get studentGender => translate('studentGender');
  String get male => translate('male');
  String get female => translate('female');
  String get editStudent => translate('editStudent');
  String get portalTagline => translate('portalTagline');
  String get roleGroup => translate('roleGroup');
  String get userFallback => translate('userFallback');
  String get administratorTitle => translate('administratorTitle');
  String get centerDirectorTitle => translate('centerDirectorTitle');
  String get centerAdministrationTitle => translate('centerAdministrationTitle');
  String get assignedUstazTitle => translate('assignedUstazTitle');
  String get studyCircleFallback => translate('studyCircleFallback');
  String get accessRestrictedTitle => translate('accessRestrictedTitle');
  String get sessionPermissionsUnverified =>
      translate('sessionPermissionsUnverified');
  String get unknownError => translate('unknownError');
  String get unableToConnectServer => translate('unableToConnectServer');
  String get justNow => translate('justNow');
  String get amLabel => translate('amLabel');
  String get pmLabel => translate('pmLabel');
  String get reminderTag => translate('reminderTag');
  String get noticeTag => translate('noticeTag');
  String get timeForPrayerDefault => translate('timeForPrayerDefault');
  String get prayerReminderBodyDefault =>
      translate('prayerReminderBodyDefault');
  String get adhanPrayerReminderTitle => translate('adhanPrayerReminderTitle');
  String get understood => translate('understood');
  String get savingProgress => translate('savingProgress');
  String get submittingProgress => translate('submittingProgress');
  String get assigningProgress => translate('assigningProgress');
  String get changeAction => translate('changeAction');
  String get copyAction => translate('copyAction');
  String get copyCodeTooltip => translate('copyCodeTooltip');
  String get activeTag => translate('activeTag');
  String get usedTag => translate('usedTag');
  String get activeLabel => translate('activeLabel');
  String get reviewAction => translate('reviewAction');
  String get languageEnglishLabel => translate('languageEnglishLabel');
  String get languageArabicLabel => translate('languageArabicLabel');
  String get languageAmharicLabel => translate('languageAmharicLabel');
  String get adminMessagingHubTitle => translate('adminMessagingHubTitle');
  String get adminMessagingHubSubtitle =>
      translate('adminMessagingHubSubtitle');
  String get messageTeacherOrParent => translate('messageTeacherOrParent');
  String get browseActiveContacts => translate('browseActiveContacts');
  String get createParentGroupTitle => translate('createParentGroupTitle');
  String get createParentGroupSubtitle =>
      translate('createParentGroupSubtitle');
  String get messageClassParentTitle => translate('messageClassParentTitle');
  String get noStudentsInClassTitle => translate('noStudentsInClassTitle');
  String get noStudentsInCircleMsg => translate('noStudentsInCircleMsg');
  String get tapToOpenConvo => translate('tapToOpenConvo');
  String get tajweedAndRecitationHeader =>
      translate('tajweedAndRecitationHeader');
  String get assignSurahGoalsHint => translate('assignSurahGoalsHint');
  String get noHomeworkFoundTitle => translate('noHomeworkFoundTitle');
  String get noStudentsInHalaqahTitle => translate('noStudentsInHalaqahTitle');
  String get noEnrolledStudentsHalaqahMsg =>
      translate('noEnrolledStudentsHalaqahMsg');
  String get reviewedStatus => translate('reviewedStatus');
  String get practicedStatus => translate('practicedStatus');
  String get needsPracticeStatus => translate('needsPracticeStatus');
  String get ratingExcellent => translate('ratingExcellent');
  String get ratingVeryGood => translate('ratingVeryGood');
  String get ratingGood => translate('ratingGood');
  String get ratingNeedsRevision => translate('ratingNeedsRevision');
  String get noLinkedChildrenTitle => translate('noLinkedChildrenTitle');
  String get noLinkedChildrenDesc => translate('noLinkedChildrenDesc');
  String get noHomeworkAssignedTitle => translate('noHomeworkAssignedTitle');
  String get noHomeworkRecordedTitle => translate('noHomeworkRecordedTitle');
  String get teachersNoHomeworkYetMsg => translate('teachersNoHomeworkYetMsg');
  String get unrecordedStatus => translate('unrecordedStatus');
  String get declinedStatus => translate('declinedStatus');
  String get reasonMedical => translate('reasonMedical');
  String get reasonFamilyEmergency => translate('reasonFamilyEmergency');
  String get reasonSchoolExam => translate('reasonSchoolExam');
  String get reasonTravel => translate('reasonTravel');
  String get reasonPersonal => translate('reasonPersonal');

  /// Localized payment status badge/row label while preserving DB enum strings.
  String localizedPaymentStatus(String status) {
    return switch (status.toLowerCase().trim()) {
      'approved' => approved,
      'submitted' => translate('toReviewTab'),
      'rejected' => rejected,
      'overdue' => overdue,
      _ => pending,
    };
  }

  /// Localized teacher daily shift attendance status label.
  String localizedTeacherAttendanceStatus(String status) {
    final normalized = switch (status.toLowerCase().trim()) {
      'present' || 'late' || 'absent' || 'excused' || 'rejected' =>
        status.toLowerCase().trim(),
      _ => 'pending',
    };
    return translate('teacherAttendanceStatus_$normalized');
  }

  /// Localized month & year string (e.g. January 2026 / يناير 2026 / ጃንዋሪ 2026).
  String formatMonthYear(DateTime dt) {
    const monthsEn = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const monthsAr = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    const monthsAm = [
      'ጃንዋሪ',
      'ፌብሩዋሪ',
      'ማርች',
      'ኤፕሪል',
      'ሜይ',
      'ጁን',
      'ጁላይ',
      'ኦገስት',
      'ሴፕቴምበር',
      'ኦክቶበር',
      'ኖቬምበር',
      'ዲሴምበር',
    ];
    final months = switch (locale.languageCode) {
      'ar' => monthsAr,
      'am' => monthsAm,
      _ => monthsEn,
    };
    return '${months[dt.month - 1]} ${dt.year}';
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['en', 'ar', 'am'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(AppLocalizations(locale));
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

/// Registered AFTER GlobalMaterialLocalizations.delegate so native Material
/// localizations (including Arabic RTL) load natively, falling back only when
/// an unsupported locale is requested.
class FallbackMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const FallbackMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      !GlobalMaterialLocalizations.delegate.isSupported(locale);

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    return SynchronousFuture<MaterialLocalizations>(
      const DefaultMaterialLocalizations(),
    );
  }

  @override
  bool shouldReload(FallbackMaterialLocalizationsDelegate old) => false;
}

/// Registered AFTER GlobalCupertinoLocalizations.delegate so native Cupertino
/// localizations (including Arabic RTL) load natively, falling back only when
/// an unsupported locale (e.g. Amharic on older engines) is requested.
class FallbackCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const FallbackCupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      !GlobalCupertinoLocalizations.delegate.isSupported(locale);

  @override
  Future<CupertinoLocalizations> load(Locale locale) {
    return SynchronousFuture<CupertinoLocalizations>(
      const DefaultCupertinoLocalizations(),
    );
  }

  @override
  bool shouldReload(FallbackCupertinoLocalizationsDelegate old) => false;
}
