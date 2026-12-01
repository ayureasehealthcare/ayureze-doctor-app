// Sample data for the screen gallery: an Ayurveda clinic in Bengaluru, a
// logged-in doctor, a handful of patients. Shapes follow lib/model/*.dart.
import 'dart:convert';

import 'fake_http.dart';

const doctorName = 'Dr. Meena Rao';

/// SharedPreferences for a signed-in doctor (lib/constant/prefConstatnt.dart).
const Map<String, Object> doctorPrefs = {
  'isLoggedIn': true,
  'authToken': 'gallery-token',
  'name': doctorName,
  'image': '',
  'phone_no': '9845012345',
  'email': 'meena.rao@ayureze.in',
  'subscription_status': 1,
  'is_filled': 1,
  'Currency Symbol': '₹',
  'Currency Code': 'INR',
  'current_language_code': 'en',
  'language_name': 'English',
  'doctorId': '12',
  'userId': '212',
  'hospital_name': 'AyurEze Wellness Clinic',
  'hospital_address': 'Jayanagar 4th Block, Bengaluru',
  // The chat's Firebase id of the doctor (FirestoreConstants.id).
  'id': 'doc-meena-uid',
  'isNotificationEnabled': true,
};

Map<String, dynamic> _hospital(int id) => {
      1: {
        'id': 1,
        'name': 'AyurEze Wellness Clinic',
        'address': 'Jayanagar 4th Block, Bengaluru'
      },
      2: {
        'id': 2,
        'name': 'Sushruta Panchakarma Centre',
        'address': 'Indiranagar, Bengaluru'
      },
    }[id]!;

Map<String, dynamic> _appt(int id, String name, String date, String time,
        String status, String treatment,
        {int hospital = 1, String? address}) =>
    {
      'id': id,
      'date': date,
      'time': time,
      'user_id': 100 + id,
      'hospital_id': hospital,
      'patient_address': address ?? 'Jayanagar, Bengaluru',
      'patient_name': name,
      'appointment_status': status,
      'treatment': treatment,
      // As the server sends it: the name without "Dr." (the screen adds it).
      'doctor_name': 'Meena Rao',
      'rate': 0,
      'review': 0,
      'user': {'id': 100 + id, 'image': 'defaultUser.png', 'fullImage': ''},
      'hospital': _hospital(hospital),
    };

final appointmentHistory = {
  'success': true,
  'data': {
    'upcoming_appointment': [
      _appt(41, 'Asha Rao', '2026-12-02', '09:30 am', 'approve',
          'Amlapitta (acidity)'),
      _appt(42, 'Ravi Kumar', '2026-12-02', '11:00 am', 'pending',
          'Sandhivata (knee pain)',
          address: 'Basavanagudi, Bengaluru'),
      _appt(43, 'Lakshmi Venkatesh', '2026-12-04', '04:30 pm', 'pending',
          'Panchakarma consultation',
          hospital: 2, address: 'HSR Layout, Bengaluru'),
      _appt(44, 'Mohammed Irfan', '2026-12-06', '10:15 am', 'approve',
          'Vata imbalance, insomnia'),
      _appt(45, 'Sunita Shah', '2026-12-03', '06:00 pm', 'cancel',
          'Skin (Kushtha) follow-up'),
    ],
    'past_appointment': [
      _appt(31, 'Kiran Patel', '2026-11-28', '10:00 am', 'complete',
          'Prameha (blood sugar) review'),
      _appt(32, 'Meena Iyer', '2026-11-26', '01:30 pm', 'complete',
          'Shirodhara session',
          hospital: 2),
      _appt(33, 'Gopal Krishnan', '2026-11-21', '05:00 pm', 'reject',
          'Migraine (Ardhavabhedaka)'),
    ],
  },
};

final emptyHistory = {
  'success': true,
  'data': {'upcoming_appointment': [], 'past_appointment': []},
};

Map<String, dynamic> _cancelled(int id, String name, int age, String date,
        String time, int amount, String address) =>
    {
      'id': id,
      'date': date,
      'time': time,
      'user_id': 100 + id,
      'patient_address': address,
      'patient_name': name,
      'age': age,
      'amount': amount,
      'user': {'id': 100 + id, 'image': 'defaultUser.png', 'fullImage': ''},
    };

final cancelledAppointments = {
  'success': true,
  'data': [
    _cancelled(45, 'Sunita Shah', 38, '2026-12-03', '06:00 pm', 600,
        'Koramangala 5th Block, Bengaluru'),
    _cancelled(36, 'Arjun Menon', 29, '2026-11-25', '11:30 am', 800,
        'Whitefield, Bengaluru'),
    _cancelled(29, 'Fatima Begum', 61, '2026-11-18', '09:00 am', 600,
        'Shivajinagar, Bengaluru'),
  ],
};

Map<String, dynamic> _note(
        int id, String title, String message, String at, String patient) =>
    {
      'id': id,
      'user_id': 100 + id,
      'doctor_id': 12,
      'title': title,
      'message': message,
      'user_type': 'doctor',
      'created_at': at,
      'updated_at': at,
      'user': {
        'id': 100 + id,
        'name': patient,
        'image': 'defaultUser.png',
        'fullImage': ''
      },
    };

final notifications = {
  'success': true,
  'data': [
    _note(
        1,
        'New appointment',
        'Asha Rao booked a clinic visit for 2 Dec at 09:30 am.',
        '2026-12-01T08:12:00.000000Z',
        'Asha Rao'),
    _note(
        2,
        'Appointment cancelled',
        'Sunita Shah cancelled her visit on 3 Dec at 06:00 pm.',
        '2026-11-30T17:40:00.000000Z',
        'Sunita Shah'),
    _note(
        3,
        'Health intake submitted',
        'Ravi Kumar filled his pre-visit intake: knee pain, worse in the mornings.',
        '2026-11-30T09:05:00.000000Z',
        'Ravi Kumar'),
    _note(
        4,
        'Payment received',
        '₹800 received from Lakshmi Venkatesh for a Panchakarma consultation.',
        '2026-11-29T14:22:00.000000Z',
        'Lakshmi Venkatesh'),
    _note(
        5,
        'Review received',
        'Kiran Patel rated the visit 5 stars: "Explained the diet very clearly."',
        '2026-11-28T19:10:00.000000Z',
        'Kiran Patel'),
    _note(
        6,
        'Lab report uploaded',
        'Meena Iyer uploaded a thyroid profile (TSH 2.1) to her records.',
        '2026-11-27T11:45:00.000000Z',
        'Meena Iyer'),
    _note(
        7,
        'New appointment',
        'Mohammed Irfan booked a video consultation for 6 Dec at 10:15 am.',
        '2026-11-26T08:30:00.000000Z',
        'Mohammed Irfan'),
  ],
};

final emptyNotifications = {'success': true, 'data': []};

Map<String, dynamic> _call(
        int id, String name, String date, String start, int seconds) =>
    {
      'id': id,
      'user_id': 100 + id,
      'doctor_id': 12,
      'date': date,
      'start_time': start,
      'duration': '$seconds',
      'doctor': {
        'id': 12,
        'name': doctorName,
        'image': '',
        'fullImage': '',
        'rate': 4.8,
        'review': 18
      },
      'user': {'id': 100 + id, 'name': name, 'fullImage': ''},
    };

final videoCalls = {
  'success': true,
  'data': [
    // Oldest first, as the server sends it (the screen reverses it).
    _call(5, 'Gopal Krishnan', '2026-11-20', '07:10 PM', 3610),
    _call(4, 'Lakshmi Venkatesh', '2026-11-24', '05:30 PM', 3725),
    _call(3, 'Asha Rao', '2026-11-27', '09:05 AM', 48),
    _call(2, 'Mohammed Irfan', '2026-11-29', '11:40 AM', 742),
    _call(1, 'Meena Iyer', '2026-11-30', '06:15 PM', 1265),
  ],
};

String _periods(List<List<String>> p) => jsonEncode([
      for (final x in p) {'start_time': x[0], 'end_time': x[1]}
    ]);

final workingHours = {
  'success': true,
  'msg': 'Working hours',
  'data': [
    for (final (i, day, periods, on) in [
      (
        1,
        'Monday',
        [
          ['09:00 am', '01:00 pm'],
          ['04:00 pm', '07:00 pm']
        ],
        1
      ),
      (
        2,
        'Tuesday',
        [
          ['09:00 am', '01:00 pm'],
          ['04:00 pm', '07:00 pm']
        ],
        1
      ),
      (
        3,
        'Wednesday',
        [
          ['09:00 am', '01:00 pm']
        ],
        1
      ),
      (
        4,
        'Thursday',
        [
          ['09:00 am', '01:00 pm'],
          ['04:00 pm', '07:00 pm']
        ],
        1
      ),
      (
        5,
        'Friday',
        [
          ['10:00 am', '02:00 pm']
        ],
        1
      ),
      (
        6,
        'Saturday',
        [
          ['09:00 am', '12:00 pm']
        ],
        1
      ),
      (
        7,
        'Sunday',
        [
          ['09:00 am', '12:00 pm']
        ],
        0
      ),
    ])
      {
        'id': i,
        'doctor_id': 12,
        'day_index': day,
        'period_list': _periods(periods),
        'status': on,
      },
  ],
};

final doctorProfile = {
  'success': true,
  'msg': 'Doctor profile',
  'data': {
    'id': 12,
    'treatment_id': 1,
    'category_id': 3,
    'expertise_id': 5,
    'hospital_id': '1,2',
    'user_id': 212,
    'image': 'defaultUser.png',
    'desc':
        'BAMS, MD (Kayachikitsa). 14 years of practice in classical Ayurveda: '
            'Panchakarma, digestive and joint disorders, lifestyle care.',
    'education': jsonEncode([
      {
        'degree': 'BAMS',
        'college': 'Government Ayurveda Medical College, Bengaluru',
        'year': '2008'
      },
      {
        'degree': 'MD (Kayachikitsa)',
        'college': 'Rajiv Gandhi University of Health Sciences',
        'year': '2012'
      },
    ]),
    'certificate': jsonEncode([
      {'certificate': 'Panchakarma Specialist', 'certificate_year': '2014'},
    ]),
    'appointment_fees': '600',
    'video_appointment_fees': '500',
    'experience': '14',
    'timeslot': '20',
    'name': doctorName,
    'dob': '1984-06-12',
    'gender': 'female',
    'start_time': '09:00 am',
    'end_time': '07:00 pm',
    'since': '2012',
    'status': 1,
    'subscription_status': 1,
    'based_on': 'commission',
    'is_popular': 1,
    'commission_amount': '10',
    'custom_timeslot': 0,
    'is_filled': 1,
    'patient_vcall': 1,
    'language': 'English',
    'created_at': '2024-02-10T10:00:00.000000Z',
    'updated_at': '2026-11-20T10:00:00.000000Z',
    'email': 'meena.rao@ayureze.in',
    'phone': '9845012345',
    'agora_token': null,
    'channel_name': null,
    'fullImage': '',
    'hospital': _hospital(1),
  },
};

final hospitals = {
  'success': true,
  'msg': 'Hospitals',
  'data': [
    {'id': 1, 'name': 'AyurEze Wellness Clinic'},
    {'id': 2, 'name': 'Sushruta Panchakarma Centre'},
    {'id': 3, 'name': 'Vaidya Shala, Mysuru'},
  ],
};

final treatments = {
  'success': true,
  'msg': 'Treatments',
  'data': [
    {'id': 1, 'name': 'Kayachikitsa (General Medicine)', 'fullImage': ''},
    {'id': 2, 'name': 'Panchakarma', 'fullImage': ''},
    {'id': 3, 'name': 'Shalakya (ENT & Eye)', 'fullImage': ''},
  ],
};

final categories = {
  'success': true,
  'msg': 'Categories',
  'data': [
    {'id': 3, 'name': 'Digestive disorders', 'fullImage': ''},
    {'id': 4, 'name': 'Joint & musculoskeletal', 'fullImage': ''},
  ],
};

final expertise = {
  'success': true,
  'msg': 'Expertise',
  'data': [
    {'id': 5, 'name': 'Amlapitta & IBS'},
    {'id': 6, 'name': 'Sandhivata (osteoarthritis)'},
  ],
};

/// Patient visit (appointment_details/{id}).
Map<String, dynamic> appointmentDetails({String status = 'approve'}) => {
      'success': true,
      'msg': 'Appointment details',
      'data': {
        'id': 41,
        'appointment_id': '#AYZ-104231',
        'user_id': 141,
        'doctor_id': 12,
        'amount': '600',
        'payment_type': 'RazorPay',
        'appointment_for': 'myself',
        'appointment_type': 'clinic',
        'patient_name': 'Asha Rao',
        'age': 41,
        'report_image': [
          'https://ayureze.org/public/images/upload/cbc-report-asha.png',
          'https://ayureze.org/public/images/upload/lipid-profile-asha.png',
        ],
        'drug_effect': 'Allergic to sulpha drugs',
        'patient_address':
            '14, 3rd Cross, Jayanagar 4th Block, Bengaluru 560011',
        'phone_no': '+91 98765 43210',
        'date': '2026-12-02',
        'time': '09:30 am',
        'payment_status': 1,
        'appointment_status': status,
        'illness_information':
            'Burning in the chest and sour belching after meals for 3 weeks; '
                'worse with spicy food and late dinners. Disturbed sleep.',
        'note': 'Prefers morning appointments. Vegetarian.',
        'pdf': null,
        'rate': 0,
        'review': 0,
        'user': {
          'id': 141,
          'image': 'defaultUser.png',
          'fullImage': '',
          'firebase_uid': 'pt-asha-uid',
        },
        'is_insured': 1,
        'policy_insurer_name': 'Star Health',
        'policy_number': 'SH-2291-776104',
      },
    };

/// Astra (astra.ayureze.in): the patient found by phone, and her intake.
final astraPatientSearch = [
  {
    'id': 'astra-pt-5521',
    'patient_id': 'pt-asha-uid',
    'name': 'Asha Rao',
    'phone': '9876543210',
  },
];

final astraLatestFill = {
  'patient_id': 'pt-asha-uid',
  'created_at': '2026-11-30T19:20:00Z',
  'primary_complaint': 'Acidity and burning after meals',
  'duration': '3 weeks',
  'severity_clues': 'Wakes at night 2-3 times a week with burning',
  'pattern_or_timing': 'Worse after late dinners, spicy food and tea',
  'sleep': 'Disturbed, 5-6 hours',
  'appetite': 'Reduced in the evenings',
  'bowel': 'Regular, occasionally loose',
  'micturition': 'Normal',
  'past_history': 'Gastritis in 2023',
  'previous_treatment': 'Pantoprazole 40 mg for 2 weeks (stopped last week)',
  'history_of_diabetes': false,
  'history_of_thyroid': true,
  'history_of_blood_pressure': false,
  'extracted_symptoms': ['Heartburn', 'Sour belching', 'Poor sleep'],
  'current_medications': ['Thyronorm 25 mcg'],
  'severity_score': 6,
};

/// Swastu co-pilot (astra.ayureze.in/api/v1/doctor/patients/`<phone>`/...).
final copilotBrief = {
  'bullets': [
    'Heartburn logged on 9 of the last 14 days, mostly after dinner',
    'Sleep averaged 5.4 h this week (down from 6.6 h)',
    'Took Avipattikar churna 11 of 14 days',
    'Weight steady at 64 kg',
  ],
  'source': 'model',
  'since': '2026-11-18',
  'flagged': ['Sleep'],
  'medicines': {
    'other': ['Pantoprazole 40 mg'],
    'flags': [
      {
        'a': 'Pantoprazole 40 mg',
        'b': 'Avipattikar churna',
        'kind': 'duplicate',
        'severity': 'moderate',
        'reason': 'Both are taken for acidity; check she is not doubling up.',
        'day': '24 Nov',
        'reviewed': false,
      },
    ],
    'pending': 1,
  },
  'visit_notes': [
    {
      'text': 'Burning is worse after late dinners and tea.',
      'day': '29 Nov',
      'appointment_id': 41,
      'seen': false,
    },
  ],
};

final copilotProgramme = {
  'programme': {
    'programme': 'digestion',
    'name': 'Agni reset (digestion)',
    'status': 'active',
    'started': '2026-10-20',
    'day': 43,
    'week': 7,
    'weeks_total': 13,
    'scores': [
      {'week': 1, 'score': 44},
      {'week': 4, 'score': 58},
      {'week': 6, 'score': 66},
    ],
    'measures': [
      {
        'kind': 'weight',
        'label': 'Weight',
        'unit': 'kg',
        'baseline': '66',
        'latest': '64',
        'trend': 'better'
      },
      {
        'kind': 'sleep',
        'label': 'Sleep',
        'unit': 'h',
        'baseline': '6.5',
        'latest': '5.4',
        'trend': 'worse'
      },
    ],
    'reviews': [
      {'day': 30, 'due': false},
      {'day': 60, 'due': false},
    ],
  },
};

Map<String, dynamic> _finding(String value) => {
      'value': value,
      'note': '',
      'provenance': 'clinician_confirmed',
      'source': 'clinician',
      'not_assessed': null,
    };

final _confirmedAssessment = {
  'id': 3,
  'version': 1,
  'status': 'confirmed',
  'doctor_name': doctorName,
  'appointment_id': '31',
  'modality': 'in_person',
  'fingerprint': 'fp-3',
  'confirmed_on': '2026-11-18',
  'fields': {
    'prakriti': _finding('vata_pitta'),
    'agni': _finding('tikshna'),
    'koshta': _finding('madhyama'),
  },
  'shared': [],
  'dismissed': [],
  'audit': [],
};

final ayurvedaView = {
  'draft': null,
  'current': _confirmedAssessment,
  'history': [_confirmedAssessment],
  'suggestions': {
    'bp': {'value': '124/82', 'from': "patient's home reading", 'detail': ''},
  },
};

final swastuReadings = {
  'readings': [
    {'kind': 'bp', 'value': '124/82', 'at': 1764460800},
    {'kind': 'weight', 'value': '64', 'at': 1764374400},
    {'kind': 'sugar_fasting', 'value': '96', 'at': 1764201600},
    {'kind': 'hb', 'value': '11.6', 'at': 1763596800},
  ],
  'watch': [
    {
      'kind': 'steps',
      'label': 'Steps',
      'unit': '/day',
      'avg': 6420,
      'days': 7,
      'before': 7100,
      'trend': '↓'
    },
    {
      'kind': 'sleep',
      'label': 'Sleep',
      'unit': 'h',
      'avg': 5.4,
      'days': 7,
      'before': 6.6,
      'trend': '↓'
    },
  ],
  'manas': {
    'mood': {'avg': 3.4, 'days': 6, 'before': 3.6, 'trend': '↓'},
  },
};

/// The default router: Laravel + Astra paths to the fixtures above.
Object? defaultRoutes(String method, Uri uri) {
  final p = uri.path;
  if (uri.host == 'ayureze.org') {
    final api = p.replaceFirst('/public/api/', '');
    switch (api) {
      case 'appointment_history':
        return appointmentHistory;
      case 'cancel_appointment':
        return cancelledAppointments;
      case 'notification':
        return notifications;
      case 'video_call_history':
        return videoCalls;
      case 'working_hours':
        return workingHours;
      case 'doctor_profile':
        return doctorProfile;
      case 'hospitals':
        return hospitals;
      case 'treatment':
        return treatments;
    }
    if (api.startsWith('categories/')) return categories;
    if (api.startsWith('expertise/')) return expertise;
    if (api.startsWith('appointment_details/')) return appointmentDetails();
    if (api.startsWith('images/') || p.contains('/images/')) {
      return reportPng == null ? null : Reply.bytes(reportPng);
    }
  }
  if (uri.host == 'astra.ayureze.in') {
    if (p.startsWith('/api/v1/patients/search/')) return astraPatientSearch;
    if (p.startsWith('/api/v1/doctor/patients/')) {
      if (p.endsWith('/brief')) return copilotBrief;
      if (p.endsWith('/programme')) return copilotProgramme;
      if (p.endsWith('/ayurveda')) return ayurvedaView;
    }
    if (p == '/api/v1/swastu/readings') return swastuReadings;
    if (p.contains('/astra-fill/patient/') && p.endsWith('/latest')) {
      return astraLatestFill;
    }
  }
  return null;
}

/// A PNG of a lab-report page (made in the test, see gallery).
List<int>? reportPng;
