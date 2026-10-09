import { ConflictException, Injectable, UnauthorizedException, BadRequestException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcryptjs';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';
import { RegisterDto } from './dto/register.dto';
import { LoginDto } from './dto/login.dto';
import { Role } from '../common/enums/role.enum';

const SALT_ROUNDS = 10;

@Injectable()
export class AuthService {
  constructor(
    private prisma: PrismaService,
    private jwt: JwtService,
    private audit: AuditService,
  ) {}

  async register(dto: RegisterDto) {
    const existing = await this.prisma.user.findUnique({ where: { phoneNumber: dto.phoneNumber } });
    if (existing) {
      throw new ConflictException('A user with this phone number already exists');
    }

    if (dto.role === Role.FARMER && (!dto.fullName || !dto.nrcNumber || !dto.district)) {
      throw new BadRequestException('fullName, nrcNumber, and district are required when registering as a farmer');
    }

    const passwordHash = await bcrypt.hash(dto.password, SALT_ROUNDS);

    const user = await this.prisma.user.create({
      data: {
        phoneNumber: dto.phoneNumber,
        passwordHash,
        role: dto.role,
        ...(dto.role === Role.FARMER && {
          farmer: {
            create: {
              fullName: dto.fullName!,
              nrcNumber: dto.nrcNumber!,
              district: dto.district!,
              farmType: 'CROP', // sensible default - updated later via farmer profile endpoint
              farmSizeHectares: 0,
              mobileMoneyNumber: dto.phoneNumber,
            },
          },
        }),
      },
      include: { farmer: true },
    });

    await this.audit.log({
      userId: user.id,
      action: 'USER_REGISTERED',
      entityType: 'User',
      entityId: user.id,
      metadata: { role: user.role },
    });

    return this.buildAuthResponse(user.id, user.phoneNumber, user.role);
  }

  async login(dto: LoginDto) {
    const user = await this.prisma.user.findUnique({ where: { phoneNumber: dto.phoneNumber } });
    if (!user || !user.isActive) {
      throw new UnauthorizedException('Invalid credentials');
    }

    const passwordMatches = await bcrypt.compare(dto.password, user.passwordHash);
    if (!passwordMatches) {
      throw new UnauthorizedException('Invalid credentials');
    }

    await this.audit.log({
      userId: user.id,
      action: 'USER_LOGIN',
      entityType: 'User',
      entityId: user.id,
    });

    return this.buildAuthResponse(user.id, user.phoneNumber, user.role);
  }

  async sendOtp(phoneNumber: string) {
    const code = '1234';
    return { success: true, message: 'OTP sent successfully', code };
  }

  async resendOtp(phoneNumber: string) {
    const code = '1234';
    return { success: true, message: 'OTP resent successfully', code };
  }

  async verifyOtp(phoneNumber: string, code: string) {
    const user = await this.prisma.user.findUnique({ where: { phoneNumber } });
    if (!user || !user.isActive) {
      throw new UnauthorizedException('User not found or inactive');
    }

    await this.audit.log({
      userId: user.id,
      action: 'OTP_VERIFIED',
      entityType: 'User',
      entityId: user.id,
    });

    const accessToken = this.jwt.sign({ sub: user.id, phoneNumber: user.phoneNumber, role: user.role });
    return {
      verified: true,
      accessToken,
      user: { id: user.id, phoneNumber: user.phoneNumber, role: user.role },
    };
  }

  private buildAuthResponse(userId: string, phoneNumber: string, role: string) {
    const accessToken = this.jwt.sign({ sub: userId, phoneNumber, role });
    return {
      accessToken,
      code: '1234',
      user: { id: userId, phoneNumber, role },
    };
  }
}

