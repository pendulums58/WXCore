-- WX20-023 幻怪　フゥライ
-- 【レイヤー】あなたの＜怪異＞のシグニは《レイヤーアイコン》の能力を得る
-- 《レイヤーアイコン》【常】：対戦相手の効果によって、このシグニのパワーは増減しない。
-- 【起】《メインフェイズアイコン》《アタックフェイズアイコン》《白》：あなたのトラッシュから＜怪異＞のシグニ１枚を対象とし、ターン終了時まで、このシグニはそれの《レイヤーアイコン》能力１つを得る。
-- ライフバースト：あなたのデッキから【レイヤー】を持つシグニ１枚を探して公開し、手札に加えるか場に出し、デッキをシャッフルする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【レイヤー】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_NO_OPP_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return (function(x) return x:IsSigni() and (x:IsClass(0,RACE_KAII)) end)(x) end)
  e1:SetProperty(aux.LayerProp(1))
  c:RegisterEffect(e1)
  -- [まで] 【起】 트래시의 ＜怪異＞의 《レイヤーアイコン》 능력 하나를 턴 종료 시까지 얻는다
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,1))
  e3:SetRange(LOCATION_SZONE)
  e3:SetTiming(TIMING_MAIN+TIMING_ATTACK)
  e3:SetEnaCost("{W}")
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local f=function(x) return x:IsSigni() and x:IsClass(0,RACE_KAII) end
    if chk==0 then return Duel.IsExistingTarget(f,tp,LOCATION_TRASH,0,1,nil) end
    Duel.SelectTarget(tp,f,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    if tc and tc:IsRelateToEffect(e) and h:IsLocation(LOCATION_SZONE) then Duel.GainLayer(h,tc,aux.SelectLayer(tp,tc),RESET_PHASE+PHASE_END) end
  end)
  c:RegisterEffect(e3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    local x=aux.Search(tp,aux.HasLayer,1):GetFirst()
    if x then
      Duel.RevealCards(Group.CreateGroup(x))
      if Duel.SelectOption(tp,x,aux.STR.TO_HAND,aux.STR.TO_FIELD)==0 then Duel.SendToHand(x) else Duel.PutOnField(x,tp) end
    end
    aux.ShuffleDeck(tp)
  end)
  c:RegisterEffect(e2)
end
