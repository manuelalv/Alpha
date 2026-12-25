#include "AlphaInteractiveDoor.h"
#include "AlphaInventoryComponent.h"
#include "AlphaPlayerCharacter.h"
#include "Components/StaticMeshComponent.h"
#include "Kismet/GameplayStatics.h"
#include "Sound/SoundBase.h"
#include "UObject/ConstructorHelpers.h"

AAlphaInteractiveDoor::AAlphaInteractiveDoor()
{
	PrimaryActorTick.bCanEverTick = true;

	USceneComponent* Root = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
	SetRootComponent(Root);

	DoorFrameMesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("DoorFrameMesh"));
	DoorFrameMesh->SetupAttachment(Root);
	DoorFrameMesh->SetMobility(EComponentMobility::Static);

	DoorPivot = CreateDefaultSubobject<USceneComponent>(TEXT("DoorPivot"));
	DoorPivot->SetupAttachment(DoorFrameMesh);
	DoorPivot->SetRelativeLocation(FVector(-54.0f, 0.0f, 0.0f));
	DoorPivot->SetMobility(EComponentMobility::Movable);

	DoorLeafMesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("DoorLeafMesh"));
	DoorLeafMesh->SetupAttachment(DoorPivot);
	DoorLeafMesh->SetRelativeLocation(FVector::ZeroVector);
	DoorLeafMesh->SetMobility(EComponentMobility::Movable);

	static ConstructorHelpers::FObjectFinder<UStaticMesh> FrameAsset(TEXT("/Game/Props/Interactive/SM_DoorFrame"));
	if (FrameAsset.Succeeded())
	{
		DoorFrameMesh->SetStaticMesh(FrameAsset.Object);
	}

	static ConstructorHelpers::FObjectFinder<UStaticMesh> LeafAsset(TEXT("/Game/Props/Interactive/SM_DoorLeaf"));
	if (LeafAsset.Succeeded())
	{
		DoorLeafMesh->SetStaticMesh(LeafAsset.Object);
	}

	static ConstructorHelpers::FObjectFinder<USoundBase> CreakSfx(TEXT("/Game/Audio/Mixkit/SFX_door_creak"));
	if (CreakSfx.Succeeded())
	{
		DoorCreakSound = CreakSfx.Object;
	}

	static ConstructorHelpers::FObjectFinder<USoundBase> LockedSfx(TEXT("/Game/Audio/Mixkit/SFX_door_locked"));
	if (LockedSfx.Succeeded())
	{
		DoorLockedSound = LockedSfx.Object;
	}
}

void AAlphaInteractiveDoor::BeginPlay()
{
	Super::BeginPlay();
	AlignPivotToSocket();
}

void AAlphaInteractiveDoor::AlignPivotToSocket()
{
	if (DoorFrameMesh && DoorFrameMesh->DoesSocketExist(TEXT("SOCKET_DoorHinge")))
	{
		DoorPivot->AttachToComponent(DoorFrameMesh, FAttachmentTransformRules::SnapToTargetNotIncludingScale, TEXT("SOCKET_DoorHinge"));
	}
	else if (DoorPivot)
	{
		DoorPivot->SetRelativeLocation(FVector(-54.0f, 0.0f, 0.0f));
	}
}

void AAlphaInteractiveDoor::Tick(float DeltaTime)
{
	Super::Tick(DeltaTime);

	if (bIsRattling)
	{
		RattleElapsed += DeltaTime;
		if (RattleElapsed >= RattleDuration)
		{
			bIsRattling = false;
			DoorPivot->SetRelativeRotation(FRotator(0.0f, CurrentYaw, 0.0f));
		}
		else
		{
			// Doble tirón metálico rápido amortiguado
			const float Alpha = RattleElapsed / RattleDuration;
			const float Jolt = FMath::Sin(Alpha * PI * 4.0f) * 3.8f * (1.0f - Alpha);
			DoorPivot->SetRelativeRotation(FRotator(0.0f, CurrentYaw + Jolt, 0.0f));
		}
		return;
	}

	if (!FMath::IsNearlyEqual(CurrentYaw, TargetYaw, 0.05f))
	{
		CurrentYaw = FMath::FInterpConstantTo(CurrentYaw, TargetYaw, DeltaTime, OpenSpeedDegPerSec);
		DoorPivot->SetRelativeRotation(FRotator(0.0f, CurrentYaw, 0.0f));
	}
}

FText AAlphaInteractiveDoor::GetInteractionPrompt_Implementation() const
{
	if (bIsOpen)
	{
		return FText::Format(FText::FromString(TEXT("Cerrar {0}")), DoorLabel);
	}
	return FText::Format(FText::FromString(TEXT("Abrir {0}")), DoorLabel);
}

void AAlphaInteractiveDoor::OnInteract_Implementation(AAlphaPlayerCharacter* Player)
{
	if (!Player || bIsRattling)
	{
		return;
	}

	if (bPermanentlySealed)
	{
		StartRattleAnimation();
		Player->NotifyHudMessage(LockedMessage);
		return;
	}

	UAlphaInventoryComponent* Inventory = Player->GetInventoryComponent();

	if (bRequiresNorthGateMasterKeys && bIsLocked)
	{
		if (Inventory && Inventory->CanUnlockNorthGate())
		{
			bIsLocked = false;
			Player->NotifyHudMessage(FText::FromString(TEXT("Los dos candados ceden. La Reja Norte se abre hacia el Patio de Ceniza...")), 5.0f);
		}
		else
		{
			const int32 Have = Inventory ? Inventory->GetMasterKeyCount() : 0;
			StartRattleAnimation();
			Player->NotifyHudMessage(FText::FromString(FString::Printf(
				TEXT("Reja Norte cerrada con dos candados (%d/2 Llaves Maestras)."), Have)));
			return;
		}
	}
	else if (bIsLocked)
	{
		if (!RequiredKeyID.IsNone() && Inventory && Inventory->HasKey(RequiredKeyID))
		{
			bIsLocked = false;
			Player->NotifyHudMessage(FText::Format(
				FText::FromString(TEXT("Usaste la llave y desbloqueaste {0}.")), DoorLabel));
		}
		else
		{
			StartRattleAnimation();
			Player->NotifyHudMessage(LockedMessage);
			return;
		}
	}

	bIsOpen = !bIsOpen;
	TargetYaw = bIsOpen ? OpenAngleDeg : 0.0f;

	if (DoorCreakSound)
	{
		UGameplayStatics::PlaySoundAtLocation(this, DoorCreakSound, GetActorLocation());
	}

	if (bIsOpen && bTriggersOtherworldOnOpen && Inventory)
	{
		Inventory->SetOtherworldActive(true);
	}
}

void AAlphaInteractiveDoor::StartRattleAnimation()
{
	bIsRattling = true;
	RattleElapsed = 0.0f;
	if (DoorLockedSound)
	{
		UGameplayStatics::PlaySoundAtLocation(this, DoorLockedSound, GetActorLocation(), 1.0f, FMath::RandRange(0.94f, 1.08f));
	}
}
