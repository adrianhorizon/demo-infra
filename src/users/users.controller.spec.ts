import { Test, TestingModule } from '@nestjs/testing';
import { NotFoundException, ConflictException } from '@nestjs/common';
import { UsersController } from './users.controller';
import { UsersService } from './users.service';
import { CreateUserDto } from './dto/create-user.dto';
import { UpdateUserDto } from './dto/update-user.dto';

const mockUsersService = {
  create: jest.fn(),
  findOne: jest.fn(),
  update: jest.fn(),
  remove: jest.fn(),
};

describe('UsersController', () => {
  let controller: UsersController;

  beforeEach(async () => {
    jest.clearAllMocks();
    const module: TestingModule = await Test.createTestingModule({
      controllers: [UsersController],
      providers: [
        {
          provide: UsersService,
          useValue: mockUsersService,
        },
      ],
    }).compile();

    controller = module.get<UsersController>(UsersController);
  });

  it('should be defined', () => {
    expect(controller).toBeDefined();
  });

  describe('create', () => {
    const dto: CreateUserDto = { name: 'Jane', email: 'jane@example.com' };
    const created = {
      id: 'uuid-1',
      ...dto,
      createdAt: new Date(),
      updatedAt: new Date(),
    };

    it('delega en UsersService.create y devuelve el usuario', async () => {
      mockUsersService.create.mockResolvedValue(created);

      const result = await controller.create(dto);

      expect(mockUsersService.create).toHaveBeenCalledWith(dto);
      expect(result).toEqual(created);
    });

    it('propaga ConflictException cuando el email ya existe', async () => {
      const error = new ConflictException(
        'Ya existe un usuario con el email jane@example.com',
      );
      mockUsersService.create.mockRejectedValue(error);

      await expect(controller.create(dto)).rejects.toThrow(ConflictException);
    });
  });

  describe('findOne', () => {
    const user = {
      id: 'uuid-1',
      name: 'Jane',
      email: 'jane@example.com',
      createdAt: new Date(),
      updatedAt: new Date(),
    };

    it('delega en UsersService.findOne con el id', async () => {
      mockUsersService.findOne.mockResolvedValue(user);

      const result = await controller.findOne('uuid-1');

      expect(mockUsersService.findOne).toHaveBeenCalledWith('uuid-1');
      expect(result).toEqual(user);
    });

    it('propaga NotFoundException cuando el usuario no existe', async () => {
      mockUsersService.findOne.mockRejectedValue(
        new NotFoundException('Usuario con id uuid-1 no encontrado'),
      );

      await expect(controller.findOne('uuid-1')).rejects.toThrow(
        NotFoundException,
      );
    });
  });

  describe('update', () => {
    const updated = {
      id: 'uuid-1',
      name: 'Jane Updated',
      email: 'jane@example.com',
      createdAt: new Date(),
      updatedAt: new Date(),
    };

    it('delega en UsersService.update con id y dto', async () => {
      mockUsersService.update.mockResolvedValue(updated);

      const dto: UpdateUserDto = { name: 'Jane Updated' };
      const result = await controller.update('uuid-1', dto);

      expect(mockUsersService.update).toHaveBeenCalledWith('uuid-1', dto);
      expect(result).toEqual(updated);
    });

    it('propaga NotFoundException cuando el usuario no existe', async () => {
      mockUsersService.update.mockRejectedValue(
        new NotFoundException('Usuario con id uuid-1 no encontrado'),
      );

      await expect(
        controller.update('uuid-1', { name: 'Foo' }),
      ).rejects.toThrow(NotFoundException);
    });

    it('propaga ConflictException cuando el nuevo email ya existe', async () => {
      mockUsersService.update.mockRejectedValue(
        new ConflictException(
          'Ya existe un usuario con el email other@example.com',
        ),
      );

      await expect(
        controller.update('uuid-1', { email: 'other@example.com' }),
      ).rejects.toThrow(ConflictException);
    });
  });

  describe('remove', () => {
    it('delega en UsersService.remove y no devuelve contenido', async () => {
      mockUsersService.remove.mockResolvedValue(undefined);

      await controller.remove('uuid-1');

      expect(mockUsersService.remove).toHaveBeenCalledWith('uuid-1');
    });

    it('propaga NotFoundException cuando el usuario no existe', async () => {
      mockUsersService.remove.mockRejectedValue(
        new NotFoundException('Usuario con id uuid-1 no encontrado'),
      );

      await expect(controller.remove('uuid-1')).rejects.toThrow(
        NotFoundException,
      );
    });
  });
});
