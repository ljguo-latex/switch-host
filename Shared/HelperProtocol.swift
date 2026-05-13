import Foundation

@objc(HelperProtocol)
protocol HelperProtocol {
    func writeHostsFile(content: String, withReply reply: @escaping (Error?) -> Void)
    func flushDNSCache(withReply reply: @escaping (Error?) -> Void)
    func getVersion(withReply reply: @escaping (String) -> Void)
}
