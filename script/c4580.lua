-- WXDi-CP02-033 一之瀬アスナ[行っくよー！]
-- 【出】：ターン終了時まで、このルリグは「【自】：対戦相手のシグニ１体がアタックしたとき、あなたはデッキの一番上のカードをチェックゾーンに置く。そのカードがアタックしたそのシグニと同じレベルのシグニの場合、そのアタックを無効にする。そのカードをチェックゾーンからトラッシュに置く。」を得る。
-- 【出】《青》：あなたのデッキの上からカードを５枚見る。それらのカードを好きな順番でデッキの一番上に戻す。
-- 【絆出】手札から＜ブルアカ＞のカードを１枚捨てる：カードを２枚引く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) then return end
    -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetRange(LOCATION_LRIG+LOCATION_ASSIST)
    g:SetCondition(function(e2,tp2,eg,ep)
      local atk=eg:GetFirst()
      return ep~=tp2 and atk and atk:IsSigni()
    end)
    g:SetOperation(function(e2,tp2,eg)
      local atk=eg:GetFirst()
      local top=Duel.GetDecktopGroup(tp2,1):GetFirst()
      if not top then return end
      Duel.SendToCheck(top)
      if atk and top:IsSigni() and top:GetLevel()==atk:GetLevel() then Duel.NegateAttack() end
      if top:IsLocation(LOCATION_CHECK) then Duel.SendToTrash(top,REASON_EFFECT) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{U}")
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()>0 then Duel.ConfirmCards(tp,g) aux.ToDeckTopInOrder(tp,g) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetCondition(aux.BondCon())
  e3:SetCost(aux.DiscardCost(1,ba))
  e3:SetOperation(function(e,tp) Duel.Draw(tp,2) end)
  c:RegisterEffect(e3)
end
