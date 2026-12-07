import AppKit
import ObjectiveC.runtime

/// Keeps macOS Liquid Glass optics optically active even when the host window
/// or panel loses key-window focus. This optional private AppKit hook verifies
/// the `_hasActiveAppearance` method signature at runtime; unsupported OS
/// versions or signatures inherit standard AppKit focus behavior.
@MainActor public enum GenieGlassAppearance {
    private static var installedClasses: Set<ObjectIdentifier> = []

    @discardableResult
    public static func installActiveAppearance<Window: NSWindow>(
        on windowClass: Window.Type,
        prefersActive: @escaping (Window) -> Bool
    ) -> Bool {
        guard #available(macOS 26.0, *) else { return false }
        let key = ObjectIdentifier(windowClass)
        if installedClasses.contains(key) { return true }
        let selector = NSSelectorFromString("_hasActiveAppearance")
        guard let method = class_getInstanceMethod(windowClass, selector),
              method_getNumberOfArguments(method) == 2,
              let booleanMethod = class_getInstanceMethod(NSWindow.self, #selector(getter: NSWindow.isKeyWindow)),
              let encoding = method_getTypeEncoding(method) else {
            return false
        }
        let returnType = method_copyReturnType(method)
        let booleanType = method_copyReturnType(booleanMethod)
        defer {
            free(returnType)
            free(booleanType)
        }
        guard strcmp(returnType, booleanType) == 0 else { return false }
        typealias AppearanceIMP = @convention(c) (AnyObject, Selector) -> ObjCBool
        let inherited = unsafeBitCast(method_getImplementation(method), to: AppearanceIMP.self)
        let block: @convention(block) (NSWindow) -> ObjCBool = { window in
            MainActor.assumeIsolated {
                guard let typed = window as? Window else {
                    return inherited(window, selector)
                }
                return prefersActive(typed) ? ObjCBool(true) : inherited(window, selector)
            }
        }
        let implementation = imp_implementationWithBlock(block)
        guard class_addMethod(windowClass, selector, implementation, encoding) else {
            imp_removeBlock(implementation)
            return false
        }
        installedClasses.insert(key)
        return true
    }
}
