import {
  Injectable,
  Logger,
  NotFoundException,
  ConflictException,
} from '@nestjs/common';
import { User } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { CreateUserDto } from './dto/create-user.dto';
import { UpdateUserDto } from './dto/update-user.dto';

/**
 * Servicio de gestión de usuarios.
 * Proporciona operaciones CRUD usando Prisma.
 */
@Injectable()
export class UsersService {
  private readonly logger = new Logger(UsersService.name);

  constructor(private readonly prisma: PrismaService) {}

  /**
   * Crea un nuevo usuario.
   * @throws ConflictException si el email ya existe.
   */
  async create(createUserDto: CreateUserDto): Promise<User> {
    const existing = await this.prisma.user.findUnique({
      where: { email: createUserDto.email },
    });
    if (existing) {
      throw new ConflictException(
        `Ya existe un usuario con el email ${createUserDto.email}`,
      );
    }
    const user = await this.prisma.user.create({ data: createUserDto });
    this.logger.log(
      `Usuario creado: id=${user.id} email=${user.email} name=${user.name}`,
    );
    return user;
  }

  /**
   * Obtiene un usuario por su identificador (UUID).
   * @throws NotFoundException si no existe el usuario.
   */
  async findOne(id: string): Promise<User> {
    const user = await this.prisma.user.findUnique({ where: { id } });
    if (!user) {
      throw new NotFoundException(`Usuario con id ${id} no encontrado`);
    }
    this.logger.log(`Usuario obtenido: id=${id} email=${user.email}`);
    return user;
  }

  /**
   * Actualiza un usuario existente.
   * @throws NotFoundException si no existe el usuario.
   * @throws ConflictException si el nuevo email ya está en uso por otro usuario.
   */
  async update(id: string, updateUserDto: UpdateUserDto): Promise<User> {
    const user = await this.findOne(id);
    if (updateUserDto.email && updateUserDto.email !== user.email) {
      const existing = await this.prisma.user.findUnique({
        where: { email: updateUserDto.email },
      });
      if (existing) {
        throw new ConflictException(
          `Ya existe un usuario con el email ${updateUserDto.email}`,
        );
      }
    }
    const updated = await this.prisma.user.update({
      where: { id },
      data: updateUserDto,
    });
    this.logger.log(
      `Usuario actualizado: id=${id} email=${updated.email} name=${updated.name}`,
    );
    return updated;
  }

  /**
   * Elimina un usuario por su identificador.
   * @throws NotFoundException si no existe el usuario.
   */
  async remove(id: string): Promise<void> {
    const user = await this.findOne(id);
    await this.prisma.user.delete({ where: { id } });
    this.logger.log(`Usuario eliminado: id=${id} email=${user.email}`);
  }
}
