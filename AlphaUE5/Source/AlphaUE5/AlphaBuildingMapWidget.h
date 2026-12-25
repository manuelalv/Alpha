#pragma once

#include "CoreMinimal.h"
#include "Blueprint/UserWidget.h"
#include "AlphaBuildingMapWidget.generated.h"

class AAlphaPlayerCharacter;

UENUM(BlueprintType)
enum class EAlphaMapDoorState : uint8
{
	Unlocked,
	Open,
	LockedKey,
	Sealed,
	NorthGateLocked
};

USTRUCT(BlueprintType)
struct FAlphaMapDoorMarker
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Map")
	FName DoorID = NAME_None;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Map")
	float WorldX_Meters = 0.0f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Map")
	float WorldZ_Meters = 0.0f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Map")
	bool bVerticalWall = true;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Map")
	EAlphaMapDoorState State = EAlphaMapDoorState::Unlocked;
};

/**
 * Plano arquitectónico 1:1 estilo Silent Hill de las 5 salas del Pabellón Alpha,
 * dibujado mediante NativePaint (FSlateDrawElement):
 * - Pasillo Central, Enfermería, Sala de Archivos, Habitación 407 y Ala de Aislamiento.
 * - Posición y flecha de orientación de Mateo en tiempo real + estado de cada puerta y Reja Norte.
 */
UCLASS(Blueprintable)
class ALPHAUE5_API UAlphaBuildingMapWidget : public UUserWidget
{
	GENERATED_BODY()

public:
	UFUNCTION(BlueprintCallable, Category = "Alpha|Map")
	void RefreshFromPlayer(AAlphaPlayerCharacter* Player);

protected:
	virtual int32 NativePaint(
		const FPaintArgs& Args,
		const FGeometry& AllottedGeometry,
		const FSlateRect& MyCullingRect,
		FSlateWindowElementList& OutDrawElements,
		int32 LayerId,
		const FWidgetStyle& InWidgetStyle,
		bool bParentEnabled) const override;

private:
	FVector2D WorldMetersToCanvas(float Wx, float Wz, const FVector2D& Origin, float Scale) const;
	void DrawRoomBox(
		const FGeometry& Geo, FSlateWindowElementList& OutList, int32& Layer,
		float X1, float Z1, float X2, float Z2,
		const FVector2D& Origin, float Scale,
		const FLinearColor& FillColor, const FLinearColor& BorderColor,
		const FString& Title, const FString& Subtitle) const;
	void DrawDoorMarker(
		const FGeometry& Geo, FSlateWindowElementList& OutList, int32& Layer,
		const FAlphaMapDoorMarker& Marker, const FVector2D& Origin, float Scale) const;

	FVector2D PlayerPosMeters = FVector2D(0.0f, 9.6f);
	float PlayerYawRad = 0.0f;
	TSet<FName> VisitedRooms;
	TArray<FAlphaMapDoorMarker> DoorMarkers;
	int32 MasterKeysOwned = 0;
	bool bHasKey407 = false;
};
