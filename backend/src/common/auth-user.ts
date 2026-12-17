import { Role } from '@prisma/client';

export interface AuthUser {
  id: string;
  email: string;
  username: string;
  fullName: string;
  role: Role;
  facilityId: string | null;
  patientId: string | null;
}

export interface JwtPayload {
  sub: string;
  role: Role;
  type: 'access' | 'refresh';
  jti?: string;
}
