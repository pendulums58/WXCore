-- WXDi-CP01-024 【アシスト】月ノ美兎　レベル２【診断】
-- 【出】：以下を３回行う。「あなたのトラッシュから対戦相手の場にあるシグニ１体と同じパワーの＜バーチャル＞のシグニを１枚まで対象とし、それをその対戦相手のシグニの正面のシグニゾーンに出す。それの【出】能力は発動しない。」
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    for i=1,3 do
      -- 같은 파워의 상대 시그니 정면이 비어 있어야 낼 수 있다(FAQ 1)
      local opps=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil)
      local function fits(x)
        if not virtual(x) then return false end
        for o in opps:Iter() do
          local fz=Duel.GetFrontZone(o:GetZone())
          if o:GetPower()==x:GetPower() and fz and Duel.GetMatchingGroup(function(y) return y:GetZone()==fz end,tp,LOCATION_SIGNI,0,nil):GetCount()==0 then return true end
        end
        return false
      end
      local x=Duel.SelectTarget(tp,fits,tp,LOCATION_TRASH,0,0,1,nil):GetFirst()
      if not x then break end
      local zs={}
      for o in opps:Iter() do
        local fz=Duel.GetFrontZone(o:GetZone())
        if o:GetPower()==x:GetPower() and fz and Duel.GetMatchingGroup(function(y) return y:GetZone()==fz end,tp,LOCATION_SIGNI,0,nil):GetCount()==0 then table.insert(zs,fz) end
      end
      local z=#zs==1 and zs[1] or Duel.SelectZone(tp,zs)
      if z then Duel.PutOnField(x,tp,true,false,false,z) end
    end
  end)
  c:RegisterEffect(e1)
end
