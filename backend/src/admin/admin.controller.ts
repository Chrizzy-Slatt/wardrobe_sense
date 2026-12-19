import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';

import {
  AccessTokenGuard,
  type AuthenticatedRequest,
} from '../auth/security/access-token.guard.js';
import { Roles, RolesGuard } from '../auth/security/roles.guard.js';
import { UserRole } from '../generated/prisma/client.js';
import { AdminService } from './admin.service.js';
import {
  AdminCreateProductDto,
  AdminCreateVariantDto,
  AdminOrdersQueryDto,
  AdminProductsQueryDto,
  AdminUpdateProductDto,
  AdminUpdateVariantDto,
  AdminUsersQueryDto,
} from './dto/admin.dto.js';

@Controller('admin')
@UseGuards(AccessTokenGuard, RolesGuard)
export class AdminController {
  constructor(private readonly adminService: AdminService) {}

  @Get('summary')
  @Roles(
    UserRole.ADMIN,
    UserRole.FULFILLMENT_MANAGER,
    UserRole.CATALOG_MANAGER,
    UserRole.SUPPORT,
  )
  async getSummary() {
    return this.adminService.getSummary();
  }

  @Get('orders')
  @Roles(UserRole.ADMIN, UserRole.FULFILLMENT_MANAGER, UserRole.SUPPORT)
  async listOrders(@Query() query: AdminOrdersQueryDto) {
    return this.adminService.listOrders(query);
  }

  @Get('orders/:id')
  @Roles(UserRole.ADMIN, UserRole.FULFILLMENT_MANAGER, UserRole.SUPPORT)
  async getOrderDetail(@Param('id', new ParseUUIDPipe()) orderId: string) {
    return this.adminService.getOrderDetail(orderId);
  }

  @Get('products')
  @Roles(UserRole.ADMIN, UserRole.CATALOG_MANAGER, UserRole.SUPPORT)
  async listProducts(@Query() query: AdminProductsQueryDto) {
    return this.adminService.listProducts(query);
  }

  @Post('products/upload-image')
  @Roles(UserRole.ADMIN, UserRole.CATALOG_MANAGER)
  async uploadProductImage(@Req() request: AuthenticatedRequest) {
    const part = await (request as unknown as {
      file: () => Promise<{
        toBuffer: () => Promise<Buffer>;
        filename: string;
        mimetype: string;
      } | undefined>;
    }).file();
    if (!part) {
      throw new BadRequestException('Image file is required.');
    }
    const buffer = await part.toBuffer();
    return this.adminService.uploadProductImage({
      buffer,
      filename: part.filename,
      mimetype: part.mimetype,
    });
  }

  @Post('products')
  @Roles(UserRole.ADMIN, UserRole.CATALOG_MANAGER)
  async createProduct(@Body() dto: AdminCreateProductDto) {
    return this.adminService.createProduct(dto);
  }

  @Patch('products/:id')
  @Roles(UserRole.ADMIN, UserRole.CATALOG_MANAGER)
  async updateProduct(
    @Param('id', new ParseUUIDPipe()) productId: string,
    @Body() dto: AdminUpdateProductDto,
  ) {
    return this.adminService.updateProduct(productId, dto);
  }

  @Delete('products/:id')
  @Roles(UserRole.ADMIN, UserRole.CATALOG_MANAGER)
  async deleteProduct(@Param('id', new ParseUUIDPipe()) productId: string) {
    return this.adminService.deleteProduct(productId);
  }

  @Post('products/:productId/variants')
  @Roles(UserRole.ADMIN, UserRole.CATALOG_MANAGER)
  async createVariant(
    @Param('productId', new ParseUUIDPipe()) productId: string,
    @Body() dto: AdminCreateVariantDto,
  ) {
    return this.adminService.createVariant(productId, dto);
  }

  @Patch('products/:productId/variants/:variantId')
  @Roles(UserRole.ADMIN, UserRole.CATALOG_MANAGER)
  async updateVariant(
    @Param('productId', new ParseUUIDPipe()) productId: string,
    @Param('variantId', new ParseUUIDPipe()) variantId: string,
    @Body() dto: AdminUpdateVariantDto,
  ) {
    return this.adminService.updateVariant(productId, variantId, dto);
  }

  @Delete('products/:productId/variants/:variantId')
  @Roles(UserRole.ADMIN, UserRole.CATALOG_MANAGER)
  async deleteVariant(
    @Param('productId', new ParseUUIDPipe()) productId: string,
    @Param('variantId', new ParseUUIDPipe()) variantId: string,
  ) {
    return this.adminService.deleteVariant(productId, variantId);
  }

  @Get('users')
  @Roles(UserRole.ADMIN, UserRole.SUPPORT)
  async listUsers(@Query() query: AdminUsersQueryDto) {
    return this.adminService.listUsers(query);
  }
}
