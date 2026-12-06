-- WX24-P4-013 占星術の巫女　リメンバ・ナイト
-- 【常】：このルリグはあなたのルリグトラッシュにあるレベル３の＜リメンバ＞と同じカード名としても扱い、そのルリグの【自】能力を得る。
-- 【出】エクシード４：【ルリグバリア】１つを得る。
-- 【起】《ゲーム１回》アストロジ《白×0》：《リコレクトアイコン》［４枚以上］あなたのデッキの一番上を公開する。このターン、この方法で公開されたシグニと同じレベルの、対戦相手のすべての領域にあるシグニは能力を失う。その後、そのシグニと同じレベルの対戦相手のシグニ１体を対象とし、それを手札に戻す。カードを１枚引く。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  -- [の間] 【常】 루리그 트래시에 있는 레벨 3 ＜リメンバ＞의 이름으로도 취급하고, 그 【自】 능력을 얻는다(FAQ 1)
  local function lv3(e,l) return l:IsType(TYPE_LRIG) and l:GetLevel()==3 and l:IsLrigType(LRIG_REMEMBER) end
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_ADD_NAME)
  e0:SetRange(LOCATION_LRIG)
  e0:SetTarget(lv3)
  c:RegisterEffect(e0)
  local g0=Effect.CreateEffect(c)
  g0:SetType(EFFECT_TYPE_SINGLE)
  g0:SetDescription(aux.Ability(id,0))
  g0:SetCode(EFFECT_GAIN_ABILITIES)
  g0:SetRange(LOCATION_LRIG)
  g0:SetTargetRange(LOCATION_LTRASH,0)
  g0:SetValue(ABILITY_AUTO)
  g0:SetTarget(lv3)
  c:RegisterEffect(g0)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetExceedCost(4)
  e1:SetOperation(function(e,tp) Duel.GainBarrier(tp,1,1) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  -- 모든 영역의 그 레벨 시그니(아래 카드·뒷면 포함, FAQ 4). 라이프 버스트 텍스트도 잃는다(FAQ 2)
  e2:SetOperation(function(e,tp)
    if not recollect(tp,4) then return end
    local x=aux.RevealTop(tp,1):GetFirst()
    if x and x:IsSigni() then
      local lv=x:GetLevel()
      -- [の間] 「このターン」 모든 영역
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_FIELD)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetTargetRange(0,LOCATION_SZONE+LOCATION_HAND+LOCATION_MDECK+LOCATION_TRASH+LOCATION_ENA+LOCATION_LIFE+LOCATION_CHECK+LOCATION_UNDER+LOCATION_MAGICBOX+LOCATION_TRAP+LOCATION_SEED)
      e1:SetTarget(function(e2,y) return y:IsType(TYPE_SIGNI) and y:GetLevel()==lv end)
      e1:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e1,tp)
      local tc=Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:GetLevel()==lv end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
      if tc then Duel.SendToHand(tc) end
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e2)
end
