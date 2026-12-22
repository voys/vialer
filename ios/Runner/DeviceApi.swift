import CoreTelephony
import Foundation

class DeviceApi: NSObject, NativeDevice {
    private let telephony = CTTelephonyNetworkInfo()

    func getRegion() throws -> String? {
        Locale.current.regionCode
    }

    func getMobileNetworkGeneration() throws -> String {
        guard let service = telephony.dataServiceIdentifier,
              let technology = telephony.serviceCurrentRadioAccessTechnology?[service] else {
            return "other"
        }

        switch technology {
        case CTRadioAccessTechnologyGPRS,
             CTRadioAccessTechnologyEdge,
             CTRadioAccessTechnologyCDMA1x:
            return "2G"
        case CTRadioAccessTechnologyWCDMA,
             CTRadioAccessTechnologyHSDPA,
             CTRadioAccessTechnologyHSUPA,
             CTRadioAccessTechnologyCDMAEVDORev0,
             CTRadioAccessTechnologyCDMAEVDORevA,
             CTRadioAccessTechnologyCDMAEVDORevB,
             CTRadioAccessTechnologyeHRPD:
            return "3G"
        case CTRadioAccessTechnologyLTE:
            return "4G"
        case CTRadioAccessTechnologyNRNSA,
             CTRadioAccessTechnologyNR:
            return "5G"
        default:
            return "other"
        }
    }
}
