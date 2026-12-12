import { IsNotEmpty, IsOptional, IsString, IsUUID, MaxLength } from 'class-validator';

export class CreateOrderDto {
  @IsUUID()
  @IsNotEmpty()
  addressId!: string;

  @IsString()
  @IsNotEmpty()
  courierCode!: string;

  @IsString()
  @IsNotEmpty()
  serviceCode!: string;

  @IsUUID()
  @IsOptional()
  quoteId?: string;

  @IsString()
  @IsOptional()
  @MaxLength(500)
  notes?: string;
}
