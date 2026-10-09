import { PrismaClient } from '@prisma/client';
import * as bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

async function main() {
  const passwordHash = await bcrypt.hash('Password123', 10);

  const insurerAdmin = await prisma.user.upsert({
    where: { phoneNumber: '+260970000001' },
    update: {},
    create: {
      phoneNumber: '+260970000001',
      passwordHash,
      role: 'INSURER_ADMIN',
    },
  });

  const product = await prisma.insuranceProduct.create({
    data: {
      name: 'Basic Crop Cover - Copperbelt',
      farmType: 'CROP',
      triggerType: 'DROUGHT',
      district: 'Copperbelt',
      rainfallMinMm: 60,
      rainfallMaxMm: 250,
      coverageAmount: 500,
      premiumAmount: 50,
      seasonStartMonth: 11,
      seasonEndMonth: 4,
    },
  });

  const farmerUser = await prisma.user.upsert({
    where: { phoneNumber: '+260977123456' },
    update: {},
    create: {
      phoneNumber: '+260977123456',
      passwordHash,
      role: 'FARMER',
      farmer: {
        create: {
          fullName: 'Chanda Mwansa',
          nrcNumber: '123456/78/9',
          district: 'Copperbelt',
          farmType: 'CROP',
          cropType: 'Maize',
          farmSizeHectares: 2.5,
          mobileMoneyNumber: '+260977123456',
        },
      },
    },
  });

  console.log('Seeded:');
  console.log('- Insurer admin login: +260970000001 / Password123');
  console.log('- Farmer login:        +260977123456 / Password123');
  console.log(`- Product: ${product.name} (${product.id})`);
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
