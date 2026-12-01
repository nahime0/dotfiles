// Native Space movement on macOS 26+ without a scripting addition.
// The bridged operation follows Hammerspoon PR #3889 (MIT):
// https://github.com/Hammerspoon/hammerspoon/pull/3889
#import <Foundation/Foundation.h>
#import <mach-o/dyld.h>
#import <mach-o/loader.h>
#import <mach-o/nlist.h>
#import <lua.h>
#import <lauxlib.h>
#import <string.h>

@interface NSObject (DotfilesSpaceMove)
- (instancetype)initWithWindows:(NSArray *)windows spaceID:(uint64_t)spaceID;
@end

// This function is local to SkyLight, so dlsym cannot resolve it. Look it up
// in the loaded image's symbol table, as the upstream fix does.
static void *findMoveOperation(void) {
    const char *path = "/System/Library/PrivateFrameworks/SkyLight.framework/Versions/A/SkyLight";
    const char *symbol = "__ZL54SLSPerformAsynchronousBridgedWindowManagementOperationP47SLSAsynchronousBridgedWindowManagementOperation";
    for (uint32_t image = 0; image < _dyld_image_count(); image++) {
        if (strcmp(_dyld_get_image_name(image), path) != 0) continue;
        const struct mach_header_64 *header = (const void *)_dyld_get_image_header(image);
        if (header->magic != MH_MAGIC_64) return NULL;
        intptr_t slide = _dyld_get_image_vmaddr_slide(image);
        const struct segment_command_64 *linkedit = NULL;
        const struct symtab_command *symtab = NULL;
        const uint8_t *cursor = (const uint8_t *)(header + 1);
        for (uint32_t commandIndex = 0; commandIndex < header->ncmds; commandIndex++) {
            const struct load_command *command = (const void *)cursor;
            if (command->cmd == LC_SYMTAB) symtab = (const void *)command;
            if (command->cmd == LC_SEGMENT_64) {
                const struct segment_command_64 *segment = (const void *)command;
                if (strncmp(segment->segname, SEG_LINKEDIT, sizeof(segment->segname)) == 0)
                    linkedit = segment;
            }
            cursor += command->cmdsize;
        }
        if (!linkedit || !symtab) return NULL;
        uintptr_t base = slide + linkedit->vmaddr - linkedit->fileoff;
        const struct nlist_64 *symbols = (const void *)(base + symtab->symoff);
        const char *strings = (const void *)(base + symtab->stroff);
        for (uint32_t i = 0; i < symtab->nsyms; i++) {
            uint32_t offset = symbols[i].n_un.n_strx;
            if (offset >= symtab->strsize || !symbols[i].n_value) continue;
            if (strcmp(strings + offset, symbol) == 0)
                return (void *)(slide + symbols[i].n_value);
        }
        return NULL;
    }
    return NULL;
}

static int moveWindow(lua_State *L) {
    lua_Integer window = luaL_checkinteger(L, 1);
    lua_Integer space = luaL_checkinteger(L, 2);
    if (window <= 0 || window > UINT32_MAX || space <= 0)
        return luaL_error(L, "invalid window or Space ID");
    typedef int64_t (*PerformOperation)(void *);
    PerformOperation perform = (PerformOperation)findMoveOperation();
    Class operationClass = NSClassFromString(@"SLSBridgedMoveWindowsToManagedSpaceOperation");
    if (!perform || ![operationClass instancesRespondToSelector:@selector(initWithWindows:spaceID:)]) {
        lua_pushnil(L);
        lua_pushliteral(L, "bridged Space movement is unavailable on this macOS version");
        return 2;
    }
    @try {
        id operation = [[operationClass alloc] initWithWindows:@[@(window)] spaceID:(uint64_t)space];
        if (!operation) return luaL_error(L, "could not create the Space move operation");
        perform((__bridge void *)operation);
        // Submission is asynchronous. The Lua caller verifies windowSpaces.
        lua_pushboolean(L, 1);
        return 1;
    } @catch (NSException *exception) {
        lua_pushnil(L);
        lua_pushstring(L, exception.reason.UTF8String);
        return 2;
    }
}

int luaopen_dotfiles_spacemove(lua_State *L) {
    lua_newtable(L);
    lua_pushcfunction(L, moveWindow);
    lua_setfield(L, -2, "moveWindow");
    return 1;
}
