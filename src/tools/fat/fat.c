#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <stdbool.h>

typedef uint8_t  u8;
typedef uint16_t u16;
typedef uint32_t u32;
typedef uint64_t u64;
typedef size_t usize;

#define null NULL

// typedef uint8_t bool;
// #define true 1
// #define false 0

typedef struct {
    u8 BootJumpInstruction[3];
    u8 OemIdentifier[8];
    u16 BytesPerSector;
    u8 SectorsPerCluster;
    u16 ReservedSectors;
    u8 FatCount;
    u16 DirEntryCount;
    u16 TotalSectors;
    u8 MediaDescriptorType;
    u16 SectorsPerFat;
    u16 SectorsPerTrack;
    u16 Heads;
    u32 HiddenSectors;
    u32 LargeSectorCount;

    // extended boot record
    u8 DriveNumber;
    u8 _Reserved;
    u8 Signature;
    u32 VolumeId;
    u8 VolumeLabel[11];
    u8 SystemId[8];
} __attribute__((packed)) BootSector;


typedef struct {
    u8 Name[11];
    u8 Attributes;
    u8 _Reserved;
    u8  CreatedTimeTenths;
    u16 CreatedTime;
    u16 CreatedDate;
    u16 AccessedDate;
    u16 FirstClusterHigh;
    u16 ModifiedTime;
    u16 ModifiedDate;
    u16 FirstClusterLow;
    u32 Size;
} __attribute__((packed)) DirectoryEntry;

BootSector g_BootSector;
u8* g_Fat = null; 
DirectoryEntry* g_RootDirectory = null;
u32 g_RootDirectoryEnd;

bool readBootSector(FILE* disk) {
    return fread(&g_BootSector, sizeof(g_BootSector), 1, disk) > 0;
}

bool readSectors(FILE* disk, u32 lba, u32 count, void* bufferOut){
    bool ok = true;
    ok = ok && (fseek(disk, lba * g_BootSector.BytesPerSector, SEEK_SET) == 0);
    ok = ok && (fread(bufferOut, g_BootSector.BytesPerSector, count, disk) == count);
    return ok;
}

bool readFat(FILE* disk){
    g_Fat = (u8*)malloc(g_BootSector.SectorsPerFat * g_BootSector.BytesPerSector);
    return readSectors(disk, g_BootSector.ReservedSectors, g_BootSector.SectorsPerFat, g_Fat);
}


bool readRootDirectory(FILE* disk){
    u32 lba = g_BootSector.ReservedSectors + g_BootSector.SectorsPerFat *  g_BootSector.FatCount;
    u32 size = g_BootSector.DirEntryCount * sizeof(DirectoryEntry);
    u32 sectors = size / g_BootSector.BytesPerSector;
    if(size % g_BootSector.BytesPerSector > 0){
        sectors ++;
    }
    g_RootDirectoryEnd = lba + sectors;
    g_RootDirectory = (DirectoryEntry*) malloc(sectors * g_BootSector.BytesPerSector);
    return readSectors(disk, lba, sectors, g_RootDirectory);
}

DirectoryEntry* findFile(const char* name){
    // Your code to read a file from the FAT filesystem
    for (u32 i = 0; i < g_BootSector.DirEntryCount; i++){
        if (memcmp(name, g_RootDirectory[i].Name, 11) == 0){
            return &g_RootDirectory[i];
        }
    }
    return null;
}

bool readFile(DirectoryEntry* fileEntry, FILE* disk, u8* outputBuffer){
    bool ok = true;
    u16 currentCluster = fileEntry->FirstClusterLow;

    do {
        u32 lba = g_RootDirectoryEnd + (currentCluster -2) * g_BootSector.SectorsPerCluster;
        ok = ok && readSectors(disk, lba, g_BootSector.SectorsPerCluster, outputBuffer);
        outputBuffer += g_BootSector.SectorsPerCluster * g_BootSector.BytesPerSector;

        u32 fatIndex = currentCluster * 3 / 2;
        u16 val;
        memcpy(&val, g_Fat + fatIndex, sizeof(u16));
        if (currentCluster % 2 == 0 ) {
            // currentCluster = (*(u16*)(g_Fat + fatIndex)) & 0x0FFF;
            currentCluster = val & 0x0FFF;

        } else {
            // currentCluster = (*(u16*)(g_Fat + fatIndex)) >> 4;
            currentCluster = val >> 4;
        }
    } while (ok && currentCluster < 0x0FF8);

    return ok;
}

int main(int argc, char* argv[]) {
    if (argc < 3){
        printf("Usage: %s <disk image> <filename>\n", argv[0]);
        return -1;
    }

    FILE* disk = fopen(argv[1], "rb");
    if (!disk) {
        fprintf(stderr, "Failed to open disk image: %s\n", argv[1]);
        return -1;
    }

    if (!readBootSector(disk)) {
        fprintf(stderr, "Failed to read boot sector\n");
        fclose(disk);
        return -2;
    }

    if (!readFat(disk)) {
        fprintf(stderr, "Failed to read FAT\n");
        fclose(disk);
        free(g_Fat);
        return -3;
    }

    if (!readRootDirectory(disk)) {
        fprintf(stderr, "Failed to read root directory\n");
        fclose(disk);
        free(g_Fat);
        free(g_RootDirectory);
        return -4;
    }

    DirectoryEntry* fileEntry = findFile(argv[2]);
    if (!fileEntry) {
        fprintf(stderr, "File not found: %s\n", argv[2]);
        free(g_Fat);
        fclose(disk);
        free(g_RootDirectory);
        return -5;
    }

    u8* buffer = (u8*)malloc(fileEntry->Size + g_BootSector.BytesPerSector);
    if(!readFile(fileEntry, disk, buffer)){
        fprintf(stderr, "Could not read file %s!\n", argv[2]);
        free(g_Fat);
        fclose(disk);
        free(g_RootDirectory);
        free(buffer);
        return -5;
    }

    for(usize i = 0; i < fileEntry->Size; i++){
        if (isprint(buffer[i])) fputc(buffer[i], stdout);
        else printf("<%02x>", buffer[i]);
    }

    printf("\n");
    free(buffer);
    free(g_Fat);
    fclose(disk);
    free(g_RootDirectory);
    return 0;

}