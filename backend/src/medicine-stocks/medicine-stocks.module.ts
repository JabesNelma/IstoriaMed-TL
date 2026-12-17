import { Module } from '@nestjs/common';
import { MedicineStocksController } from './medicine-stocks.controller';
import { MedicineStocksService } from './medicine-stocks.service';

@Module({
  controllers: [MedicineStocksController],
  providers: [MedicineStocksService],
})
export class MedicineStocksModule {}
