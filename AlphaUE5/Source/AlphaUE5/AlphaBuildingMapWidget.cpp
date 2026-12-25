#include "AlphaBuildingMapWidget.h"
#include "AlphaInteractiveDoor.h"
#include "AlphaInventoryComponent.h"
#include "AlphaPlayerCharacter.h"
#include "EngineUtils.h"
#include "Rendering/DrawElements.h"
#include "Styling/CoreStyle.h"

void UAlphaBuildingMapWidget::RefreshFromPlayer(AAlphaPlayerCharacter* Player)
{
	VisitedRooms.Add(TEXT("corridor"));

	if (Player)
	{
		// Inverso de g2u(): UE (X_cm, Y_cm, Z_cm) -> plano metros (X = UE.X/100, Z = -UE.Y/100)
		const FVector Loc = Player->GetActorLocation();
		PlayerPosMeters = FVector2D(Loc.X / 100.0f, -Loc.Y / 100.0f);
		PlayerYawRad = FMath::DegreesToRadians(Player->GetActorRotation().Yaw);

		if (PlayerPosMeters.X > 2.3f && PlayerPosMeters.Y > 4.0f)
		{
			VisitedRooms.Add(TEXT("infirmary"));
		}
		else if (PlayerPosMeters.X < -2.3f && PlayerPosMeters.Y > -3.5f)
		{
			VisitedRooms.Add(TEXT("archives"));
		}
		else if (PlayerPosMeters.X < -2.3f && PlayerPosMeters.Y < -7.0f)
		{
			VisitedRooms.Add(TEXT("room407"));
		}
		else if (PlayerPosMeters.X > 2.3f && PlayerPosMeters.Y < -6.5f)
		{
			VisitedRooms.Add(TEXT("isolation"));
		}

		if (UAlphaInventoryComponent* Inv = Player->GetInventoryComponent())
		{
			MasterKeysOwned = Inv->GetMasterKeyCount();
			bHasKey407 = Inv->HasKey(UAlphaInventoryComponent::KeyID_Room407);
		}
	}

	// Reconstruir marcadores de puertas con su estado real en el mundo
	TMap<FName, EAlphaMapDoorState> LiveDoorStates;
	if (Player && Player->GetWorld())
	{
		for (TActorIterator<AAlphaInteractiveDoor> It(Player->GetWorld()); It; ++It)
		{
			const AAlphaInteractiveDoor* Door = *It;
			if (!Door || Door->DoorID.IsNone())
			{
				continue;
			}
			EAlphaMapDoorState State = EAlphaMapDoorState::Unlocked;
			if (Door->bPermanentlySealed)
			{
				State = EAlphaMapDoorState::Sealed;
			}
			else if (Door->bRequiresNorthGateMasterKeys && Door->bIsLocked)
			{
				State = EAlphaMapDoorState::NorthGateLocked;
			}
			else if (Door->bIsLocked)
			{
				State = EAlphaMapDoorState::LockedKey;
			}
			else if (Door->IsDoorOpen())
			{
				State = EAlphaMapDoorState::Open;
			}
			LiveDoorStates.Add(Door->DoorID, State);
		}
	}

	auto ResolveState = [&LiveDoorStates](FName Id, EAlphaMapDoorState Fallback) -> EAlphaMapDoorState
	{
		if (const EAlphaMapDoorState* Found = LiveDoorStates.Find(Id))
		{
			return *Found;
		}
		return Fallback;
	};

	DoorMarkers.Reset();
	DoorMarkers.Add({ TEXT("infirmary"), 2.3f, 7.1f, true, ResolveState(TEXT("infirmary"), EAlphaMapDoorState::Unlocked) });
	DoorMarkers.Add({ TEXT("archives"), -2.3f, 0.0f, true, ResolveState(TEXT("archives"), EAlphaMapDoorState::Unlocked) });
	DoorMarkers.Add({ TEXT("isolation"), 2.3f, -10.0f, true, ResolveState(TEXT("isolation"), EAlphaMapDoorState::Unlocked) });
	DoorMarkers.Add({ TEXT("room407"), -2.3f, -10.4f, true, ResolveState(TEXT("room407"), bHasKey407 ? EAlphaMapDoorState::Unlocked : EAlphaMapDoorState::LockedKey) });
	DoorMarkers.Add({ TEXT("south_exit"), 0.0f, 12.0f, false, ResolveState(TEXT("south_exit"), EAlphaMapDoorState::Sealed) });
	DoorMarkers.Add({ TEXT("north_gate"), 0.0f, -18.5f, false, ResolveState(TEXT("north_gate"), MasterKeysOwned >= 2 ? EAlphaMapDoorState::Unlocked : EAlphaMapDoorState::NorthGateLocked) });
}

FVector2D UAlphaBuildingMapWidget::WorldMetersToCanvas(float Wx, float Wz, const FVector2D& Origin, float Scale) const
{
	return Origin + FVector2D(Wx * Scale, Wz * Scale);
}

void UAlphaBuildingMapWidget::DrawRoomBox(
	const FGeometry& Geo, FSlateWindowElementList& OutList, int32& Layer,
	float X1, float Z1, float X2, float Z2,
	const FVector2D& Origin, float Scale,
	const FLinearColor& FillColor, const FLinearColor& BorderColor,
	const FString& Title, const FString& Subtitle) const
{
	const FVector2D P1 = WorldMetersToCanvas(X1, Z1, Origin, Scale);
	const FVector2D P2 = WorldMetersToCanvas(X2, Z2, Origin, Scale);
	const FVector2D MinP(FMath::Min(P1.X, P2.X), FMath::Min(P1.Y, P2.Y));
	const FVector2D BoxSize(FMath::Abs(P2.X - P1.X), FMath::Abs(P2.Y - P1.Y));
	const FSlateBrush* WhiteBrush = FCoreStyle::Get().GetBrush(TEXT("WhiteBrush"));

	FSlateDrawElement::MakeBox(
		OutList, ++Layer,
		Geo.ToPaintGeometry(BoxSize, FSlateLayoutTransform(MinP)),
		WhiteBrush, ESlateDrawEffect::None, FillColor);

	TArray<FVector2D> BorderPts = {
		MinP,
		FVector2D(MinP.X + BoxSize.X, MinP.Y),
		MinP + BoxSize,
		FVector2D(MinP.X, MinP.Y + BoxSize.Y),
		MinP
	};
	FSlateDrawElement::MakeLines(OutList, ++Layer, Geo.ToPaintGeometry(), BorderPts, ESlateDrawEffect::None, BorderColor, true, 2.2f);

	const FSlateFontInfo TitleFont = FCoreStyle::GetDefaultFontStyle("Bold", 11);
	const FSlateFontInfo SubFont = FCoreStyle::GetDefaultFontStyle("Regular", 9);
	const FVector2D Center = MinP + BoxSize * 0.5f;

	FSlateDrawElement::MakeText(
		OutList, ++Layer,
		Geo.ToPaintGeometry(FVector2D(BoxSize.X, 18.0f), FSlateLayoutTransform(FVector2D(MinP.X + 6.0f, Center.Y - 12.0f))),
		Title, TitleFont, ESlateDrawEffect::None, FLinearColor(0.14f, 0.11f, 0.09f, 0.96f));

	if (!Subtitle.IsEmpty())
	{
		FSlateDrawElement::MakeText(
			OutList, ++Layer,
			Geo.ToPaintGeometry(FVector2D(BoxSize.X, 16.0f), FSlateLayoutTransform(FVector2D(MinP.X + 6.0f, Center.Y + 4.0f))),
			Subtitle, SubFont, ESlateDrawEffect::None, FLinearColor(0.32f, 0.22f, 0.18f, 0.88f));
	}
}

void UAlphaBuildingMapWidget::DrawDoorMarker(
	const FGeometry& Geo, FSlateWindowElementList& OutList, int32& Layer,
	const FAlphaMapDoorMarker& Marker, const FVector2D& Origin, float Scale) const
{
	FLinearColor Color(0.18f, 0.62f, 0.28f, 1.0f);
	switch (Marker.State)
	{
	case EAlphaMapDoorState::Open:            Color = FLinearColor(0.15f, 0.72f, 0.38f, 1.0f); break;
	case EAlphaMapDoorState::Unlocked:        Color = FLinearColor(0.26f, 0.56f, 0.28f, 1.0f); break;
	case EAlphaMapDoorState::LockedKey:       Color = FLinearColor(0.84f, 0.16f, 0.14f, 1.0f); break;
	case EAlphaMapDoorState::Sealed:          Color = FLinearColor(0.55f, 0.12f, 0.12f, 1.0f); break;
	case EAlphaMapDoorState::NorthGateLocked: Color = FLinearColor(0.88f, 0.44f, 0.10f, 1.0f); break;
	}

	const FVector2D Center = WorldMetersToCanvas(Marker.WorldX_Meters, Marker.WorldZ_Meters, Origin, Scale);
	const FVector2D Half = Marker.bVerticalWall ? FVector2D(3.5f, 11.0f) : FVector2D(16.0f, 3.5f);
	const FSlateBrush* WhiteBrush = FCoreStyle::Get().GetBrush(TEXT("WhiteBrush"));

	FSlateDrawElement::MakeBox(
		OutList, ++Layer,
		Geo.ToPaintGeometry(Half * 2.0f, FSlateLayoutTransform(Center - Half)),
		WhiteBrush, ESlateDrawEffect::None, Color);
}

int32 UAlphaBuildingMapWidget::NativePaint(
	const FPaintArgs& Args,
	const FGeometry& AllottedGeometry,
	const FSlateRect& MyCullingRect,
	FSlateWindowElementList& OutDrawElements,
	int32 LayerId,
	const FWidgetStyle& InWidgetStyle,
	bool bParentEnabled) const
{
	int32 Layer = Super::NativePaint(Args, AllottedGeometry, MyCullingRect, OutDrawElements, LayerId, InWidgetStyle, bParentEnabled);
	const FVector2D Size = AllottedGeometry.GetLocalSize();
	if (Size.X < 64.0f || Size.Y < 64.0f)
	{
		return Layer;
	}

	const FSlateBrush* WhiteBrush = FCoreStyle::Get().GetBrush(TEXT("WhiteBrush"));

	// Fondo pergamino hospitalario envejecido estilo Silent Hill
	FSlateDrawElement::MakeBox(
		OutDrawElements, ++Layer,
		AllottedGeometry.ToPaintGeometry(Size, FSlateLayoutTransform(FVector2D::ZeroVector)),
		WhiteBrush, ESlateDrawEffect::None, FLinearColor(0.80f, 0.76f, 0.67f, 0.98f));

	const TArray<FVector2D> Frame = {
		FVector2D(10.0f, 10.0f),
		FVector2D(Size.X - 10.0f, 10.0f),
		FVector2D(Size.X - 10.0f, Size.Y - 10.0f),
		FVector2D(10.0f, Size.Y - 10.0f),
		FVector2D(10.0f, 10.0f)
	};
	FSlateDrawElement::MakeLines(OutDrawElements, ++Layer, AllottedGeometry.ToPaintGeometry(), Frame, ESlateDrawEffect::None, FLinearColor(0.28f, 0.24f, 0.20f, 0.75f), true, 2.0f);

	// Encabezado arquitectónico
	FSlateDrawElement::MakeText(
		OutDrawElements, ++Layer,
		AllottedGeometry.ToPaintGeometry(FVector2D(Size.X - 36.0f, 24.0f), FSlateLayoutTransform(FVector2D(20.0f, 18.0f))),
		TEXT("SANATORIO SANTA CLARA — PABELLON ALPHA (PLANTA 1)  |  ESCALA 1:1"),
		FCoreStyle::GetDefaultFontStyle("Bold", 13), ESlateDrawEffect::None, FLinearColor(0.18f, 0.14f, 0.11f, 0.96f));

	// Cálculo de escala uniforme para cubrir X:[-10..+10.5] m y Z:[-23..+13] m
	const float ScaleX = (Size.X - 80.0f) / 21.5f;
	const float ScaleY = (Size.Y - 100.0f) / 36.5f;
	const float Scale = FMath::Max(4.0f, FMath::Min(ScaleX, ScaleY));
	const FVector2D Origin(Size.X * 0.5f, Size.Y * 0.5f + 5.0f * Scale);

	const FLinearColor WallCol(0.20f, 0.17f, 0.14f, 0.96f);
	const FLinearColor VisitedCol(0.76f, 0.72f, 0.63f, 0.95f);
	const FLinearColor UnvisitedCol(0.64f, 0.60f, 0.52f, 0.78f);
	const FLinearColor OtherworldCol = VisitedRooms.Contains(TEXT("isolation"))
		? FLinearColor(0.76f, 0.52f, 0.45f, 0.92f)
		: UnvisitedCol;

	// Las 5 salas reales del Pabellón Alpha
	DrawRoomBox(AllottedGeometry, OutDrawElements, Layer, -2.3f, -22.1f, 2.3f, 12.1f, Origin, Scale, VisitedCol, WallCol, TEXT("PASILLO"), TEXT("REJA NORTE ↑"));
	DrawRoomBox(AllottedGeometry, OutDrawElements, Layer, 2.3f, 4.0f, 9.2f, 10.2f, Origin, Scale, VisitedRooms.Contains(TEXT("infirmary")) ? VisitedCol : UnvisitedCol, WallCol, TEXT("ENFERMERIA"), TEXT("CASILLERO #02"));
	DrawRoomBox(AllottedGeometry, OutDrawElements, Layer, -9.3f, -3.1f, -2.3f, 3.1f, Origin, Scale, VisitedRooms.Contains(TEXT("archives")) ? VisitedCol : UnvisitedCol, WallCol, TEXT("ARCHIVOS"), TEXT("CASILLERO #02"));
	DrawRoomBox(AllottedGeometry, OutDrawElements, Layer, -9.3f, -13.5f, -2.3f, -7.3f, Origin, Scale, VisitedRooms.Contains(TEXT("room407")) ? VisitedCol : UnvisitedCol, WallCol, TEXT("CUARTO 407"), TEXT("CLARA REYES"));
	DrawRoomBox(AllottedGeometry, OutDrawElements, Layer, 2.3f, -13.1f, 9.8f, -6.9f, Origin, Scale, OtherworldCol, WallCol, TEXT("AISLAMIENTO"), TEXT("OTHERWORLD"));

	// Marcadores de estado de puertas + Reja Norte
	for (const FAlphaMapDoorMarker& Marker : DoorMarkers)
	{
		DrawDoorMarker(AllottedGeometry, OutDrawElements, Layer, Marker, Origin, Scale);
	}

	// Flecha roja de posición y orientación en tiempo real de Mateo
	const FVector2D P = WorldMetersToCanvas(PlayerPosMeters.X, PlayerPosMeters.Y, Origin, Scale);
	const FVector2D Fwd(FMath::Cos(PlayerYawRad), -FMath::Sin(PlayerYawRad));
	const FVector2D Right(-Fwd.Y, Fwd.X);
	const TArray<FVector2D> Arrow = {
		P + Fwd * 11.0f,
		P - Fwd * 7.0f + Right * 6.5f,
		P - Fwd * 4.0f,
		P - Fwd * 7.0f - Right * 6.5f,
		P + Fwd * 11.0f
	};
	FSlateDrawElement::MakeLines(OutDrawElements, ++Layer, AllottedGeometry.ToPaintGeometry(), Arrow, ESlateDrawEffect::None, FLinearColor(0.86f, 0.14f, 0.12f, 1.0f), true, 2.8f);

	// Leyenda inferior derecha
	const FVector2D LegPos(Size.X - 245.0f, Size.Y - 92.0f);
	FSlateDrawElement::MakeBox(
		OutDrawElements, ++Layer,
		AllottedGeometry.ToPaintGeometry(FVector2D(228.0f, 74.0f), FSlateLayoutTransform(LegPos)),
		WhiteBrush, ESlateDrawEffect::None, FLinearColor(0.85f, 0.81f, 0.72f, 0.94f));

	const FString LegendText = FString::Printf(
		TEXT("LEYENDA  |  LLAVES MAESTRAS: %d/2\n[Verde] Abierta   [Rojo] Cerrada\n[Naranja] Reja Norte   [Flecha] Mateo"),
		MasterKeysOwned);
	FSlateDrawElement::MakeText(
		OutDrawElements, ++Layer,
		AllottedGeometry.ToPaintGeometry(FVector2D(216.0f, 64.0f), FSlateLayoutTransform(LegPos + FVector2D(8.0f, 8.0f))),
		LegendText, FCoreStyle::GetDefaultFontStyle("Regular", 9), ESlateDrawEffect::None, FLinearColor(0.16f, 0.13f, 0.10f, 0.96f));

	return Layer;
}
