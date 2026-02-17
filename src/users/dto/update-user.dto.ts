import { PartialType } from '@nestjs/swagger';
import { CreateUserDto } from './create-user.dto';

/**
 * DTO para la actualización parcial de un usuario.
 * Todos los campos son opcionales.
 */
export class UpdateUserDto extends PartialType(CreateUserDto) {}
