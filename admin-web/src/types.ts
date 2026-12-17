export type Role =
  | 'PATIENT'
  | 'DOCTOR'
  | 'NURSE'
  | 'MIDWIFE'
  | 'HOSPITAL_ADMIN'
  | 'SUPER_ADMIN';

export interface AuthUser {
  id: string;
  email: string;
  username: string;
  fullName: string;
  role: Role;
  facilityId: string | null;
  facility?: { id: string; name: string; code: string } | null;
  patient?: { id: string; fullName: string } | null;
}

export interface Session {
  accessToken: string;
  refreshToken: string;
  user: AuthUser;
}

export interface Facility {
  id: string;
  name: string;
  code: string;
  municipality?: string | null;
  address?: string | null;
}

export interface Patient {
  id: string;
  fullName: string;
  birthDate: string | null;
  birthYear: number | null;
  gender: string | null;
  bloodType: string | null;
  allergies: string | null;
  phone: string | null;
  facilityId: string | null;
  facility?: { id: string; name: string; code: string } | null;
}

export interface UserRow {
  id: string;
  email: string;
  username: string;
  fullName: string;
  role: Role;
  facilityId: string | null;
  facility?: { id: string; name: string; code: string } | null;
  isActive: boolean;
}

export interface Prescription {
  id: string;
  medicineName: string;
  dosage: string;
  frequencyPerDay: number;
  durationDays: number;
}

export interface Consultation {
  id: string;
  subjective: string;
  assessmentDiagnosis: string | null;
  treatmentPlan: string | null;
  facilityName: string;
  createdAt: string;
  patient: { id: string; fullName: string };
  examiner: { id: string; fullName: string; role: string };
  prescriptions: Prescription[];
}

export interface MedicineStock {
  id: string;
  medicineName: string;
  quantity: number;
  unit: string;
  minimumQuantity: number;
  facilityId: string;
  facility?: { id: string; name: string; code: string };
}

export interface DoctorSchedule {
  id: string;
  doctorId: string;
  scheduleDate: string;
  startTime: string;
  endTime: string;
  isPresent: boolean;
  facilityId: string;
  doctor: { id: string; fullName: string; role: string };
  facility?: { id: string; name: string; code: string };
}
