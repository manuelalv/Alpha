#include "AlphaGameMode.h"
#include "AlphaHUD.h"
#include "AlphaPlayerCharacter.h"

AAlphaGameMode::AAlphaGameMode()
{
	DefaultPawnClass = AAlphaPlayerCharacter::StaticClass();
	HUDClass = AAlphaHUD::StaticClass();
}
