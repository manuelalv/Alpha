#include "AlphaInteractiveLocker.h"
#include "AlphaInventoryComponent.h"
#include "AlphaPlayerCharacter.h"
#include "Components/StaticMeshComponent.h"
#include "Kismet/GameplayStatics.h"
#include "Sound/SoundBase.h"
#include "UObject/ConstructorHelpers.h"

AAlphaInteractiveLocker::AAlphaInteractiveLocker()
{
	PrimaryActorTick.bCanEverTick = true;

	USceneComponent* Root = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
	SetRootComponent(Root);

	LockerFrameMesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("LockerFrameMesh"));
	LockerFrameMesh->SetupAttachment(Root);
	LockerFrameMesh->SetMobility(EComponentMobility::Static);

	// Fallback exacto equivalente a z = +0.256 m -> -25.6 cm frontal en coordenadas UE5/Blender
	DoorPivot = CreateDefaultSubobject<USceneComponent>(TEXT("DoorPivot"));
	DoorPivot->SetupAttachment(LockerFrameMesh);
	DoorPivot->SetRelativeLocation(FVector(-26.0f, -25.6f, 0.0f));
	DoorPivot->SetMobility(EComponentMobility::Movable);

	LockerDoorMesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("LockerDoorMesh"));
	LockerDoorMesh->SetupAttachment(DoorPivot);
	LockerDoorMesh->SetRelativeLocation(FVector::ZeroVector);
	LockerDoorMesh->SetMobility(EComponentMobility::Movable);

	HiddenItemMesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("HiddenItemMesh"));
	HiddenItemMesh->SetupAttachment(LockerFrameMesh);
	HiddenItemMesh->SetRelativeLocation(FVector(2.0f, -4.0f, 101.0f));
	HiddenItemMesh->SetRelativeRotation(FRotator(85.0f, 22.0f, 0.0f));
	HiddenItemMesh->SetRelativeScale3D(FVector(0.85f));
	HiddenItemMesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	HiddenItemMesh->SetVisibility(false);

	static ConstructorHelpers::FObjectFinder<UStaticMesh> FrameAsset(TEXT("/Game/Props/Interactive/SM_LockerFrame"));
	if (FrameAsset.Succeeded())
	{
		LockerFrameMesh->SetStaticMesh(FrameAsset.Object);
	}

	static ConstructorHelpers::FObjectFinder<UStaticMesh> DoorAsset(TEXT("/Game/Props/Interactive/SM_LockerDoor"));
	if (DoorAsset.Succeeded())
	{
		LockerDoorMesh->SetStaticMesh(DoorAsset.Object);
	}

	static ConstructorHelpers::FObjectFinder<UStaticMesh> KeyAsset(TEXT("/Game/Props/Interactive/SM_KeyItem"));
	if (KeyAsset.Succeeded())
	{
		HiddenItemMesh->SetStaticMesh(KeyAsset.Object);
	}

	static ConstructorHelpers::FObjectFinder<USoundBase> OpenSfx(TEXT("/Game/Audio/Mixkit/SFX_locker_open"));
	if (OpenSfx.Succeeded())
	{
		LockerOpenSound = OpenSfx.Object;
	}

	static ConstructorHelpers::FObjectFinder<USoundBase> JamSfx(TEXT("/Game/Audio/Mixkit/SFX_door_locked"));
	if (JamSfx.Succeeded())
	{
		LockerJammedSound = JamSfx.Object;
	}

	static ConstructorHelpers::FObjectFinder<USoundBase> PickupSfx(TEXT("/Game/Audio/Mixkit/SFX_key_pickup"));
	if (PickupSfx.Succeeded())
	{
		KeyPickupSound = PickupSfx.Object;
	}
}

void AAlphaInteractiveLocker::BeginPlay()
{
	Super::BeginPlay();
	AlignSockets();
	if (HiddenItemMesh)
	{
		HiddenItemMesh->SetVisibility(false);
	}
}

void AAlphaInteractiveLocker::AlignSockets()
{
	if (!LockerFrameMesh)
	{
		return;
	}

	if (LockerFrameMesh->DoesSocketExist(TEXT("SOCKET_DoorHinge")))
	{
		DoorPivot->AttachToComponent(LockerFrameMesh, FAttachmentTransformRules::SnapToTargetNotIncludingScale, TEXT("SOCKET_DoorHinge"));
	}
	else
	{
		DoorPivot->SetRelativeLocation(FVector(-26.0f, -25.6f, 0.0f));
	}

	if (HiddenItemMesh)
	{
		if (LockerFrameMesh->DoesSocketExist(TEXT("SOCKET_HiddenItem")))
		{
			HiddenItemMesh->AttachToComponent(LockerFrameMesh, FAttachmentTransformRules::SnapToTargetNotIncludingScale, TEXT("SOCKET_HiddenItem"));
			HiddenItemMesh->SetRelativeRotation(FRotator(85.0f, 22.0f, 0.0f));
			HiddenItemMesh->SetRelativeScale3D(FVector(0.85f));
		}
		else
		{
			HiddenItemMesh->SetRelativeLocation(FVector(2.0f, -4.0f, 101.0f));
		}
	}
}

void AAlphaInteractiveLocker::Tick(float DeltaTime)
{
	Super::Tick(DeltaTime);

	if (bIsRattling)
	{
		RattleElapsed += DeltaTime;
		if (RattleElapsed >= RattleDuration)
		{
			bIsRattling = false;
			DoorPivot->SetRelativeRotation(FRotator(0.0f, 0.0f, 0.0f));
		}
		else
		{
			// Tirón hacia afuera (-6.5° y rebote) cuando está atascado por el óxido
			const float Alpha = RattleElapsed / RattleDuration;
			const float Pull = -FMath::Abs(FMath::Sin(Alpha * PI * 2.0f)) * 6.5f * (1.0f - Alpha * 0.35f);
			DoorPivot->SetRelativeRotation(FRotator(0.0f, Pull, 0.0f));
		}
		return;
	}

	if (!FMath::IsNearlyEqual(CurrentYaw, TargetYaw, 0.05f))
	{
		CurrentYaw = FMath::FInterpConstantTo(CurrentYaw, TargetYaw, DeltaTime, OpenSpeedDegPerSec);
		DoorPivot->SetRelativeRotation(FRotator(0.0f, CurrentYaw, 0.0f));
		if (!bIsOpen && FMath::IsNearlyZero(CurrentYaw, 0.5f) && HiddenItemMesh)
		{
			HiddenItemMesh->SetVisibility(false);
		}
	}
}

FText AAlphaInteractiveLocker::GetInteractionPrompt_Implementation() const
{
	if (!bIsOpen)
	{
		return FText::Format(FText::FromString(TEXT("Abrir {0}")), LockerLabel);
	}
	if (!HiddenKeyID.IsNone() && !bItemTaken)
	{
		return FText::Format(FText::FromString(TEXT("Recoger objeto dentro de {0}")), LockerLabel);
	}
	return FText::Format(FText::FromString(TEXT("Cerrar {0}")), LockerLabel);
}

void AAlphaInteractiveLocker::OnInteract_Implementation(AAlphaPlayerCharacter* Player)
{
	if (!Player || bIsRattling)
	{
		return;
	}

	if (bIsJammed)
	{
		StartJammedAnimation();
		Player->NotifyHudMessage(JammedMessage);
		return;
	}

	if (!bIsOpen)
	{
		bIsOpen = true;
		TargetYaw = OpenAngleDeg;
		if (LockerOpenSound)
		{
			UGameplayStatics::PlaySoundAtLocation(this, LockerOpenSound, GetActorLocation(), 1.0f, FMath::RandRange(0.92f, 1.08f));
		}

		if (!HiddenKeyID.IsNone() && !bItemTaken)
		{
			if (HiddenItemMesh)
			{
				HiddenItemMesh->SetVisibility(true);
			}
			Player->NotifyHudMessage(FText::FromString(TEXT("Algo metalico brilla en el estante interior...")));
		}
		else
		{
			Player->NotifyHudMessage(EmptyMessage);
		}
		return;
	}

	if (!HiddenKeyID.IsNone() && !bItemTaken)
	{
		bItemTaken = true;
		if (HiddenItemMesh)
		{
			HiddenItemMesh->SetVisibility(false);
		}
		if (KeyPickupSound)
		{
			UGameplayStatics::PlaySoundAtLocation(this, KeyPickupSound, GetActorLocation());
		}

		if (UAlphaInventoryComponent* Inventory = Player->GetInventoryComponent())
		{
			const FText Name = HiddenKeyDisplayName.IsEmpty()
				? FText::FromName(HiddenKeyID)
				: HiddenKeyDisplayName;
			Inventory->AddKey(HiddenKeyID, Name, HiddenKeyDescription, HiddenKeySecretNote);
			Player->NotifyHudMessage(FText::Format(FText::FromString(TEXT("Recogiste: {0}")), Name), 4.5f);
		}
		return;
	}

	// Cerrar casillero
	bIsOpen = false;
	TargetYaw = 0.0f;
	if (LockerOpenSound)
	{
		UGameplayStatics::PlaySoundAtLocation(this, LockerOpenSound, GetActorLocation(), 0.9f, 0.85f);
	}
}

void AAlphaInteractiveLocker::StartJammedAnimation()
{
	bIsRattling = true;
	RattleElapsed = 0.0f;
	if (LockerJammedSound)
	{
		UGameplayStatics::PlaySoundAtLocation(this, LockerJammedSound, GetActorLocation(), 1.0f, FMath::RandRange(0.95f, 1.12f));
	}
}
