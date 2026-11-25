import 'package:flutter_test/flutter_test.dart';
import 'package:ridonova/core/network/api_response.dart';
import 'package:ridonova/features/home/data/models/ride_models.dart';
import 'package:ridonova/features/home/data/repositories/ride_repository.dart';

class MockRouteRideRepository implements RideRepository {
  ApiResponse<RouteResponse>? mockRouteResponse;

  @override
  Future<ApiResponse<RouteResponse>> getRoute(RouteRequest request) async {
    return mockRouteResponse ??
        ApiResponse.success(
          RouteResponse(
            distanceKm: 12.7,
            durationMinutes: 20,
            polyline:
                r"}~gnDakfvM?@?J@HZbA?L@NXAtCk@Lx@Hd@Lj@Fd@D@@d@Jh@Dd@Ff@Nn@@FPv@HXHOPKJGh@QXIRGXCdAG|@EpAGLAD?hAE\Cz@CdCMbBKl@CdCKpEOJAd@AJ?\?V?~@?P?N?p@Cl@?vACjCEH?`A?T?R?JA~@GdBQbDg@tCe@vEs@f@Ir@Kj@Eh@C`@Br@FJ@XDz@Hr@JtBVrD`@pANlC`@XDTo@DIp@iC`BoGNi@BKBODK`BcG?K\sAFQLWHY@E~@gDFWJ]`@wADSDMRw@Nk@lAmELe@L]Po@|@cDH[RHy@vCGVY|@K^b@PD@`@P~@^B@FBp@XHB^NDBvBx@DBLDNFHBJDTJLDHBJDHDLDLDRHTHz@\NDRHjAd@LDhAb@l@VHDD@NFNDXLVHPHZJFBHD`A^z@\FBxAj@zAl@NFp@Vn@Vx@Zn@THDr@Vt@X`A^RHVLd@RPFDBTJPHLDHDD@LADBxDzA`C`Ar@XD@D?DCDEBG`@sAZk@P]NUDI`@i@HGDE`@OPAV?zBG`CAj@BN@hAJv@Jb@Dr@HLBnIhBHJNHbBRj@Dn@DjCLbAH~BVxAXb@Lf@J~@Dh@BB?jDLzAFL?Z?\?H?X?x@EtBGn@CvDa@v@IL?VFFO|BiArAs@FENOVWl@o@f@q@d@y@Tk@@CCMCQBWBYPmAHe@BOJu@NOPIHAn@BTn@DLHZJZ\z@LXPXNTNLVTZRd@R`@\r@Td@Z`@^NNRNVLRJbBd@hA\d@P^Pb@X`@ZV\R^Zz@Lx@Dx@JhA\hA^j@r@n@vAv@p@`@n@x@l@~@`@l@d@f@d@VrB|@jAd@VFZ@`@?t@INCJGPINKzAg@PG@AlBs@b@Mt@Mj@IvDk@l@SFEDC@ABABA@ABABAB?B?@?B?B?B@B@@@B@b@Ej@ExFy@pDe@JCLAJATEJAhC[xCYPAZEvBSxHu@vAKt@AfADpAJ`@HNBHCH@D@B@DDDF@DjA`@j@d@rCdB\RpAv@t@`@v@b@x@VlAHF?TAFEFCH?H?j@E`@GVK`@QvAmAFIbAyAFMj@cADKBCDIHOfCwFpBkEZs@HS\RLHNJNFLHRFN?RAzAc@N?P?XDv@f@b@X`C|AvClBdAp@rBzAn@TjAJvAFXAb@G@CFUJKNINAPBNHJNDR?Rt@BpBBnCF\?P@V?v@B@?pADN@jADfDJ|@B`CFrBF@?V@F@NY?Ar@uAHMBM?E@IO{@GQESCSAK[AY?YAASFq@BoAIAYAe@AAj@?VCdB[TU?{@G",
          ),
        );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Route Polyline Accuracy Tests', () {
    test('RideModel parses encoded route_polyline into non-empty routePoints', () {
      final json = {
        'id': 'RIDE-1234',
        'status': 'accepted',
        'pickupAddress': 'Nirankari Sarovar',
        'pickupLat': 28.7180,
        'pickupLng': 77.2064,
        'dropAddress': 'Gurdwara Bangla Sahib',
        'dropLat': 28.6289,
        'dropLng': 77.2065,
        'route_polyline':
            r"}~gnDakfvM?@?J@HZbA?L@NXAtCk@Lx@Hd@Lj@Fd@D@@d@Jh@Dd@Ff@Nn@@FPv@HXHOPKJGh@QXIRGXCdAG|@EpAGLAD?hAE\Cz@CdCMbBKl@CdCKpEOJAd@AJ?\?V?~@?P?N?p@Cl@?vACjCEH?`A?T?R?JA~@GdBQbDg@tCe@vEs@f@Ir@Kj@Eh@C`@Br@FJ@XDz@Hr@JtBVrD`@pANlC`@XDTo@DIp@iC`BoGNi@BKBODK`BcG?K\sAFQLWHY@E~@gDFWJ]`@wADSDMRw@Nk@lAmELe@L]Po@|@cDH[RHy@vCGVY|@K^b@PD@`@P~@^B@FBp@XHB^NDBvBx@DBLDNFHBJDTJLDHBJDHDLDLDRHTHz@\NDRHjAd@LDhAb@l@VHDD@NFNDXLVHPHZJFBHD`A^z@\FBxAj@zAl@NFp@Vn@Vx@Zn@THDr@Vt@X`A^RHVLd@RPFDBTJPHLDHDD@LADBxDzA`C`Ar@XD@D?DCDEBG`@sAZk@P]NUDI`@i@HGDE`@OPAV?zBG`CAj@BN@hAJv@Jb@Dr@HLBnIhBHJNHbBRj@Dn@DjCLbAH~BVxAXb@Lf@J~@Dh@BB?jDLzAFL?Z?\?H?X?x@EtBGn@CvDa@v@IL?VFFO|BiArAs@FENOVWl@o@f@q@d@y@Tk@@CCMCQBWBYPmAHe@BOJu@NOPIHAn@BTn@DLHZJZ\z@LXPXNTNLVTZRd@R`@\r@Td@Z`@^NNRNVLRJbBd@hA\d@P^Pb@X`@ZV\R^Zz@Lx@Dx@JhA\hA^j@r@n@vAv@p@`@n@x@l@~@`@l@d@f@d@VrB|@jAd@VFZ@`@?t@INCJGPINKzAg@PG@AlBs@b@Mt@Mj@IvDk@l@SFEDC@ABABA@ABABAB?B?@?B?B?B@B@@@B@b@Ej@ExFy@pDe@JCLAJATEJAhC[xCYPAZEvBSxHu@vAKt@AfADpAJ`@HNBHCH@D@B@DDDF@DjA`@j@d@rCdB\RpAv@t@`@v@b@x@VlAHF?TAFEFCH?H?j@E`@GVK`@QvAmAFIbAyAFMj@cADKBCDIHOfCwFpBkEZs@HS\RLHNJNFLHRFN?RAzAc@N?P?XDv@f@b@X`C|AvClBdAp@rBzAn@TjAJvAFXAb@G@CFUJKNINAPBNHJNDR?Rt@BpBBnCF\?P@V?v@B@?pADN@jADfDJ|@B`CFrBF@?V@F@NY?Ar@uAHMBM?E@IO{@GQESCSAK[AY?YAASFq@BoAIAYAe@AAj@?VCdB[TU?{@G",
      };

      final ride = RideModel.fromJson(json);
      expect(ride.routePoints.isNotEmpty, true);
      expect(ride.routePoints.length, greaterThan(20));
      // First point is near Nirankari Sarovar
      expect(ride.routePoints.first.latitude, closeTo(28.718, 0.01));
      expect(ride.routePoints.first.longitude, closeTo(77.206, 0.01));
      // Last point is near Gurdwara Bangla Sahib
      expect(ride.routePoints.last.latitude, closeTo(28.628, 0.01));
      expect(ride.routePoints.last.longitude, closeTo(77.206, 0.01));
    });
  });
}
