-- WXDi-P04-002 世界逆流 (ピース)
-- 【使用条件】【チーム】＜アンシエント・サプライズ＞
-- このゲームの間、あなたは以下の能力を得る。
-- 『【自】《ターン１回》：あなたのターンの間、あなたのシグニ１体が場に出たとき、以下の３つから１つを選ぶ。
-- ①場に出たそのシグニが赤の場合、対戦相手のパワー8000以下のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。
-- ②場に出たそのシグニが青の場合、カードを１枚引く。
-- ③場に出たそのシグニが緑の場合、【エナチャージ１】をする。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return Duel.IsTeam(tp,"アンシエント・サプライズ") end)
  e1:SetOperation(function(e,tp)
    -- [の間] 「このゲームの間」 플레이어가 얻는 【自】. 색이 맞지 않아도 강제로 발동하고 하나만 고른다(FAQ 1·2)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Stringid(id,3))
    e1:SetCode(EVENT_ON_PLAY)
    e1:SetCountLimit(1)
    e1:SetCondition(function(e2,tp2,eg)
      local x=eg:GetFirst()
      return Duel.GetTurnPlayer()==tp and x:GetControler()==tp and x:IsSigni()
    end)
    e1:SetOperation(function(e2,tp2,eg)
      local x=eg:GetFirst()
      local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))
      if m==0 and x:IsColor(COLOR_RED) then
        local lim=aux.BanishPowerLimit(e2,8000)
        local tc=Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:GetPower()<=lim end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
        if tc and Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then Duel.Banish(tc) end
      elseif m==1 and x:IsColor(COLOR_BLUE) then
        Duel.Draw(tp,1)
      elseif m==2 and x:IsColor(COLOR_GREEN) then
        Duel.EnaCharge(tp,1)
      end
    end)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
