import { NotFoundException, ConflictException } from '@nestjs/common';
import { Test, TestingModule } from '@nestjs/testing';
import { User } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { UsersService } from './users.service';
import { CreateUserDto } from './dto/create-user.dto';
import { UpdateUserDto } from './dto/update-user.dto';

const mockPrisma = {
  user: {
    findUnique: jest.fn(),
    findFirst: jest.fn(),
    create: jest.fn(),
    update: jest.fn(),
    delete: jest.fn(),
    remove: jest.fn(),
  },
};

describe('UsersService', () => {
  let service: UsersService;

  beforeEach(async () => {
    jest.clearAllMocks();
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        UsersService,
        { provide: PrismaService, useValue: mockPrisma },
      ],
    }).compile();

    service = module.get<UsersService>(UsersService);
  });

  it('should be defined', () => {
    expect(service).toBeDefined();
  });

  describe('create', () => {
    const dto: CreateUserDto = { name: 'John', email: 'john@example.com' };
    const created = {
      id: 'uuid-1',
      ...dto,
      createdAt: new Date(),
      updatedAt: new Date(),
    };

    it('creates a user when email is unique', async () => {
      mockPrisma.user.findUnique.mockResolvedValue(null);
      mockPrisma.user.create.mockResolvedValue(created);

      const result = await service.create(dto);
      expect(result).toEqual(created);
      expect(mockPrisma.user.findUnique).toHaveBeenCalledWith({
        where: { email: dto.email },
      });
      expect(mockPrisma.user.create).toHaveBeenCalledWith({ data: dto });
    });

    it('throws ConflictException when email exists', async () => {
      mockPrisma.user.findUnique.mockResolvedValue(created);

      await expect(service.create(dto)).rejects.toThrow(ConflictException);
      expect(mockPrisma.user.create).not.toHaveBeenCalled();
    });
  });

  describe('findOne', () => {
    const user = {
      id: 'uuid-1',
      name: 'John',
      email: 'john@example.com',
      createdAt: new Date(),
      updatedAt: new Date(),
    };

    it('returns user when found', async () => {
      mockPrisma.user.findUnique.mockResolvedValue(user);

      const result = await service.findOne('uuid-1');
      expect(result).toEqual(user);
      expect(mockPrisma.user.findUnique).toHaveBeenCalledWith({
        where: { id: 'uuid-1' },
      });
    });

    it('throws NotFoundException when not found', async () => {
      mockPrisma.user.findUnique.mockResolvedValue(null);

      await expect(service.findOne('uuid-unknown')).rejects.toThrow(
        NotFoundException,
      );
    });
  });

  describe('update', () => {
    const existing = {
      id: 'uuid-1',
      name: 'John',
      email: 'john@example.com',
      createdAt: new Date(),
      updatedAt: new Date(),
    };

    it('updates user when new email is unique', async () => {
      mockPrisma.user.findUnique
        .mockResolvedValueOnce(existing)
        .mockResolvedValueOnce(null);
      mockPrisma.user.update.mockResolvedValue({
        ...existing,
        name: 'Jane',
      });

      const result = await service.update('uuid-1', {
        name: 'Jane',
      } as UpdateUserDto);
      expect(result.name).toBe('Jane');
    });

    it('throws ConflictException when new email is taken', async () => {
      // update() llama findOne(id) → findUnique(where.id) y luego findUnique(where.email)
      mockPrisma.user.findUnique.mockReset();
      mockPrisma.user.findUnique
        .mockResolvedValueOnce(existing)
        .mockResolvedValueOnce({
          id: 'other',
          email: 'other@example.com',
          name: 'Other',
          createdAt: new Date(),
          updatedAt: new Date(),
        } as User);

      await expect(
        service.update('uuid-1', {
          email: 'other@example.com',
        } as UpdateUserDto),
      ).rejects.toThrow(ConflictException);
    });

    it('throws NotFoundException when user does not exist', async () => {
      mockPrisma.user.findUnique.mockResolvedValueOnce(null);

      await expect(
        service.update('uuid-unknown', { name: 'Foo' } as UpdateUserDto),
      ).rejects.toThrow(NotFoundException);
      expect(mockPrisma.user.update).not.toHaveBeenCalled();
    });

    it('updates only email when provided and unique', async () => {
      mockPrisma.user.findUnique
        .mockResolvedValueOnce(existing)
        .mockResolvedValueOnce(null);
      const updatedUser = { ...existing, email: 'new@example.com' };
      mockPrisma.user.update.mockResolvedValue(updatedUser);

      const result = await service.update('uuid-1', {
        email: 'new@example.com',
      } as UpdateUserDto);

      expect(result.email).toBe('new@example.com');
      expect(mockPrisma.user.update).toHaveBeenCalledWith({
        where: { id: 'uuid-1' },
        data: { email: 'new@example.com' },
      });
    });

    it('does not check email uniqueness when email is unchanged', async () => {
      mockPrisma.user.findUnique.mockResolvedValueOnce(existing);
      mockPrisma.user.update.mockResolvedValue({
        ...existing,
        name: 'Updated',
      });

      await service.update('uuid-1', { name: 'Updated' } as UpdateUserDto);

      expect(mockPrisma.user.findUnique).toHaveBeenCalledTimes(1);
      expect(mockPrisma.user.update).toHaveBeenCalledWith({
        where: { id: 'uuid-1' },
        data: { name: 'Updated' },
      });
    });
  });

  describe('remove', () => {
    const user = {
      id: 'uuid-1',
      name: 'John',
      email: 'john@example.com',
      createdAt: new Date(),
      updatedAt: new Date(),
    };

    it('deletes user when found', async () => {
      mockPrisma.user.findUnique.mockResolvedValue(user);
      mockPrisma.user.delete.mockResolvedValue(user);

      await service.remove('uuid-1');
      expect(mockPrisma.user.findUnique).toHaveBeenCalledWith({
        where: { id: 'uuid-1' },
      });
      expect(mockPrisma.user.delete).toHaveBeenCalledWith({
        where: { id: 'uuid-1' },
      });
    });

    it('throws NotFoundException when user does not exist', async () => {
      mockPrisma.user.findUnique.mockResolvedValueOnce(null);

      await expect(service.remove('uuid-unknown')).rejects.toThrow(
        NotFoundException,
      );
      expect(mockPrisma.user.delete).not.toHaveBeenCalled();
    });
  });
});
